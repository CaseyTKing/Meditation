// Gentle placeholder loops for layers without a real audio file (port of PlaceholderSynth.swift).
// Each loop is 30 s of mono audio that wraps seamlessly.
import type { SoundLayer } from '../model/domain'

export const SYNTH_RATE = 32_000
const SECONDS = 30

class Gen {
  rng: number
  pink = new Float32Array(7)
  brown = 0
  lp1 = 0; lp2 = 0; hp = 0; hpIn = 0
  env = 0
  chirpUntil = -1; chirpStart = 0; chirpPhase = 0
  grainLeft = 0

  constructor(seed: number) { this.rng = seed | 1 }

  random() {
    let x = this.rng
    x ^= x << 13; x ^= x >>> 17; x ^= x << 5
    this.rng = x
    return ((x >>> 0) / 4294967296) * 2 - 1
  }
  chance(perSecond: number) { return (this.random() + 1) / 2 < perSecond / SYNTH_RATE }
  pinkNoise() {
    const w = this.random(), p = this.pink
    p[0] = 0.99886 * p[0] + w * 0.0555179
    p[1] = 0.99332 * p[1] + w * 0.0750759
    p[2] = 0.969 * p[2] + w * 0.153852
    p[3] = 0.8665 * p[3] + w * 0.3104856
    p[4] = 0.55 * p[4] + w * 0.5329522
    p[5] = -0.7616 * p[5] - w * 0.016898
    const out = p[0] + p[1] + p[2] + p[3] + p[4] + p[5] + p[6] + w * 0.5362
    p[6] = w * 0.115926
    return out * 0.11
  }
  brownNoise() { this.brown = (this.brown + 0.02 * this.random()) / 1.02; return this.brown * 3.5 }
  lowpass(x: number, a: number, second = false) {
    if (second) { this.lp2 += a * (x - this.lp2); return this.lp2 }
    this.lp1 += a * (x - this.lp1); return this.lp1
  }
  highpass(x: number, a: number) { this.hp = a * (this.hp + x - this.hpIn); this.hpIn = x; return this.hp }
  swell(t: number, period: number, floor: number) { return floor + (1 - floor) * ((1 - Math.cos((2 * Math.PI * t) / period)) / 2) }

  sample(layer: SoundLayer, t: number): number {
    switch (layer) {
      case 'rain': {
        let s = this.highpass(this.random(), 0.92) * 0.35 + this.lowpass(this.pinkNoise(), 0.3) * 0.5
        if (this.chance(28)) this.env = 0.4 + 0.6 * Math.abs(this.random())
        this.env *= 0.993
        return s + this.highpass(this.random(), 0.6) * this.env * 0.5
      }
      case 'fire': {
        const s = this.lowpass(this.brownNoise(), 0.08) * 0.8 + this.pinkNoise() * 0.08
        if (this.chance(6)) this.env = 0.5 + 0.5 * Math.abs(this.random())
        if (this.chance(30)) this.env = Math.max(this.env, 0.15 * Math.abs(this.random()))
        this.env *= 0.985
        return s + this.highpass(this.random(), 0.5) * this.env
      }
      case 'forest': {
        let s = this.lowpass(this.pinkNoise(), 0.2) * 0.35 * this.swell(t, 10, 0.6)
        if (t > this.chirpUntil && this.chance(0.35)) {
          this.chirpStart = t
          this.chirpUntil = t + 0.12 * (2 + Math.floor(Math.abs(this.random()) * 2))
        }
        if (t < this.chirpUntil) {
          const local = (t - this.chirpStart) % 0.12
          this.chirpPhase += (2 * Math.PI * (2600 + (1400 * local) / 0.12)) / SYNTH_RATE
          s += Math.sin(this.chirpPhase) * Math.sin((Math.PI * local) / 0.12) * 0.12
        }
        return s
      }
      case 'ocean': {
        const wave = this.swell(t, 7.5, 0.15)
        return this.lowpass(this.brownNoise(), 0.05 + 0.25 * wave) * wave + this.lowpass(this.pinkNoise(), 0.6, true) * wave * 0.25
      }
      case 'leaves': {
        let s = this.lowpass(this.pinkNoise(), 0.1) * 0.1
        if (this.grainLeft <= 0 && this.chance(1.6)) this.grainLeft = Math.floor(SYNTH_RATE * (0.15 + Math.abs(this.random()) * 0.2))
        if (this.grainLeft > 0) {
          this.grainLeft--
          if (this.chance(900)) this.env = 0.6 + 0.4 * Math.abs(this.random())
        }
        this.env *= 0.97
        return s + this.highpass(this.random(), 0.75) * this.env * 0.6
      }
      case 'crickets': {
        const chirp = (freq: number, period: number, offset: number) => {
          const local = (t + offset) % period
          let gate = 0
          for (let k = 0; k < 3; k++) {
            const start = k * 0.05
            if (local >= start && local < start + 0.03) gate = Math.sin((Math.PI * (local - start)) / 0.03)
          }
          return Math.sin(2 * Math.PI * freq * t) * gate
        }
        return chirp(4400, 1, 0) * 0.18 + chirp(4950, 0.75, 0.31) * 0.11 + this.lowpass(this.pinkNoise(), 0.08) * 0.12
      }
      case 'purr': {
        const rate = 0.5 + 0.5 * Math.sin(2 * Math.PI * 26 * t)
        return this.lowpass(this.lowpass(this.brownNoise(), 0.03), 0.04, true) * rate * this.swell(t, 2.5, 0.35) * 2.2
      }
      case 'wind': {
        const gust = this.swell(t, 10, 0.25)
        return this.lowpass(this.pinkNoise(), 0.02 + 0.06 * gust) * gust * 1.6
      }
      case 'snoring': {
        const local = t % 5
        const inhale = local < 1.6 ? Math.sin((Math.PI * local) / 1.6) : 0
        const exhale = local >= 2 && local < 4 ? Math.sin((Math.PI * (local - 2)) / 2) * 0.35 : 0
        const rumble = 0.5 + 0.5 * Math.sin(2 * Math.PI * 38 * t)
        return this.lowpass(this.brownNoise(), 0.05) * (inhale * rumble * 1.6 + exhale)
      }
    }
  }
}

export function renderLayer(layer: SoundLayer): Float32Array {
  const n = SYNTH_RATE * SECONDS
  const fade = Math.floor(SYNTH_RATE * 1.5)
  let seed = 2166136261
  for (const ch of layer) seed = Math.imul(seed ^ ch.charCodeAt(0), 16777619)
  const g = new Gen(seed)
  const out = new Float32Array(n + fade)
  for (let i = 0; i < out.length; i++) out[i] = g.sample(layer, i / SYNTH_RATE)
  // Crossfade the tail into the head so the loop has no click.
  for (let i = 0; i < fade; i++) {
    const a = i / fade
    out[i] = out[i] * a + out[n + i] * (1 - a)
  }
  const loop = out.subarray(0, n)
  let peak = 0
  for (let i = 0; i < n; i++) peak = Math.max(peak, Math.abs(loop[i]))
  const gain = peak > 0 ? 0.55 / peak : 0
  for (let i = 0; i < n; i++) loop[i] *= gain
  return loop
}
