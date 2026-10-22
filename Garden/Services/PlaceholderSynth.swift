import Foundation

/// Generates gentle placeholder loops for layers whose `.m4a` file is missing (§7.5).
/// Each loop is 30 s of mono audio that wraps seamlessly; every periodic envelope
/// divides the loop length, and the random parts are crossfaded across the seam.
enum PlaceholderSynth {
    static let sampleRate = 44_100.0
    static let seconds = 30.0

    static func render(_ layer: SoundLayer) -> [Float] {
        let n = Int(sampleRate * seconds)
        let fade = Int(sampleRate * 1.5)
        let seed = layer.rawValue.utf8.reduce(UInt64(1469598103934665603)) { ($0 ^ UInt64($1)) &* 1099511628211 }
        var g = Generator(seed: seed | 1)
        var out = [Float](repeating: 0, count: n + fade)
        for i in 0..<out.count {
            out[i] = g.sample(layer, t: Double(i) / sampleRate)
        }
        // Crossfade the tail into the head so the loop has no click.
        for i in 0..<fade {
            let a = Float(i) / Float(fade)
            out[i] = out[i] * a + out[n + i] * (1 - a)
        }
        out.removeLast(fade)
        let peak = out.reduce(0) { max($0, abs($1)) }
        let gain = peak > 0 ? 0.55 / peak : 0
        return out.map { $0 * gain }
    }

    private struct Generator {
        var rng: UInt64
        // Filter state
        var pink = [Float](repeating: 0, count: 7)
        var brown: Float = 0
        var lp1: Float = 0, lp2: Float = 0, hp: Float = 0, hpIn: Float = 0
        // Event state
        var eventEnv: Float = 0, eventTone: Float = 0
        var chirpUntil = -1.0, chirpStart = 0.0, chirpPhase = 0.0
        var grainLeft = 0

        init(seed: UInt64) { rng = seed }

        mutating func random() -> Float {
            rng ^= rng << 13; rng ^= rng >> 7; rng ^= rng << 17
            return Float(rng % 2_000_001) / 1_000_000 - 1
        }

        mutating func chance(_ perSecond: Double) -> Bool {
            Double(random() + 1) / 2 < perSecond / PlaceholderSynth.sampleRate
        }

        mutating func white() -> Float { random() }

        /// Paul Kellet's pink-noise filter.
        mutating func pinkNoise() -> Float {
            let w = random()
            pink[0] = 0.99886 * pink[0] + w * 0.0555179
            pink[1] = 0.99332 * pink[1] + w * 0.0750759
            pink[2] = 0.96900 * pink[2] + w * 0.1538520
            pink[3] = 0.86650 * pink[3] + w * 0.3104856
            pink[4] = 0.55000 * pink[4] + w * 0.5329522
            pink[5] = -0.7616 * pink[5] - w * 0.0168980
            let p = pink[0] + pink[1] + pink[2] + pink[3] + pink[4] + pink[5] + pink[6] + w * 0.5362
            pink[6] = w * 0.115926
            return p * 0.11
        }

        mutating func brownNoise() -> Float {
            brown = (brown + 0.02 * random()) / 1.02
            return brown * 3.5
        }

        mutating func lowpass(_ x: Float, _ a: Float, second: Bool = false) -> Float {
            if second { lp2 += a * (x - lp2); return lp2 }
            lp1 += a * (x - lp1); return lp1
        }

        mutating func highpass(_ x: Float, _ a: Float) -> Float {
            hp = a * (hp + x - hpIn)
            hpIn = x
            return hp
        }

        /// A raised-cosine envelope with the given period (must divide the loop length).
        func swell(_ t: Double, period: Double, floor: Float) -> Float {
            floor + (1 - floor) * Float((1 - cos(2 * .pi * t / period)) / 2)
        }

        mutating func sample(_ layer: SoundLayer, t: Double) -> Float {
            switch layer {
            case .rain:
                var s = highpass(white(), 0.92) * 0.35 + lowpass(pinkNoise(), 0.3) * 0.5
                if chance(28) { eventEnv = 0.4 + 0.6 * abs(random()) }
                eventEnv *= 0.993
                s += highpass(white(), 0.6) * eventEnv * 0.5
                return s
            case .fire:
                var s = lowpass(brownNoise(), 0.08) * 0.8 + pinkNoise() * 0.08
                if chance(6) { eventEnv = 0.5 + 0.5 * abs(random()) }
                if chance(30) { eventEnv = max(eventEnv, 0.15 * abs(random())) }
                eventEnv *= 0.985
                s += highpass(white(), 0.5) * eventEnv
                return s
            case .forest:
                var s = lowpass(pinkNoise(), 0.2) * 0.35 * swell(t, period: 10, floor: 0.6)
                if t > chirpUntil && chance(0.35) {
                    chirpStart = t; chirpUntil = t + 0.12 * Double(2 + Int(abs(random()) * 2))
                }
                if t < chirpUntil {
                    let local = (t - chirpStart).truncatingRemainder(dividingBy: 0.12)
                    let f = 2600 + 1400 * local / 0.12
                    chirpPhase += 2 * .pi * f / PlaceholderSynth.sampleRate
                    let env = Float(sin(.pi * local / 0.12))
                    s += Float(sin(chirpPhase)) * env * 0.12
                }
                return s
            case .ocean:
                let wave = swell(t, period: 7.5, floor: 0.15)
                return lowpass(brownNoise(), 0.05 + 0.25 * wave) * wave + lowpass(pinkNoise(), 0.6, second: true) * wave * 0.25
            case .leaves:
                var s = lowpass(pinkNoise(), 0.1) * 0.1
                if grainLeft <= 0 && chance(1.6) { grainLeft = Int(PlaceholderSynth.sampleRate * (0.15 + Double(abs(random())) * 0.2)) }
                if grainLeft > 0 {
                    grainLeft -= 1
                    if chance(900) { eventEnv = 0.6 + 0.4 * abs(random()) }
                }
                eventEnv *= 0.97
                s += highpass(white(), 0.75) * eventEnv * 0.6
                return s
            case .crickets:
                func chirp(_ t: Double, freq: Double, period: Double, offset: Double) -> Float {
                    let local = (t + offset).truncatingRemainder(dividingBy: period)
                    var gate: Float = 0
                    for k in 0..<3 {
                        let start = Double(k) * 0.05
                        if local >= start && local < start + 0.03 { gate = Float(sin(.pi * (local - start) / 0.03)) }
                    }
                    return Float(sin(2 * .pi * freq * t)) * gate
                }
                return chirp(t, freq: 4400, period: 1.0, offset: 0) * 0.18
                    + chirp(t, freq: 4950, period: 0.75, offset: 0.31) * 0.11
                    + lowpass(pinkNoise(), 0.08) * 0.12
            case .purr:
                let rate = 0.5 + 0.5 * sin(2 * .pi * 26 * t)
                let breath = swell(t, period: 2.5, floor: 0.35)
                return lowpass(lowpass(brownNoise(), 0.03), 0.04, second: true) * Float(rate) * breath * 2.2
            case .wind:
                let gust = swell(t, period: 10, floor: 0.25)
                return lowpass(pinkNoise(), 0.02 + 0.06 * gust) * gust * 1.6
            case .snoring:
                let local = t.truncatingRemainder(dividingBy: 5)
                let inhale: Float = local < 1.6 ? Float(sin(.pi * local / 1.6)) : 0
                let exhale: Float = local >= 2 && local < 4 ? Float(sin(.pi * (local - 2) / 2)) * 0.35 : 0
                let rumble = Float(0.5 + 0.5 * sin(2 * .pi * 38 * t))
                return lowpass(brownNoise(), 0.05) * (inhale * rumble * 1.6 + exhale)
            }
        }
    }
}
