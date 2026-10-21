import Foundation
import Testing
@testable import Garden

@MainActor
struct PlayerModelTests {
    private func model(_ type: SessionType = .calm, minutes: Int = 10, timer: Int = 0) -> PlayerModel {
        PlayerModel(config: SessionConfig(type: type, minutes: minutes, sound: .preset(.rain)), sleepTimerMinutes: timer)
    }

    @Test func finishesAtFullLength() {
        let m = model()
        m.advance(by: 599)
        #expect(!m.isFinished)
        m.advance(by: 5)
        #expect(m.isFinished)
        #expect(m.elapsed == 600)
        #expect(m.counts)
    }

    @Test func shorterSleepTimerEndsEarlyAndStillCounts() {
        let m = model(minutes: 20, timer: 15)
        #expect(m.endsAt == 900)
        #expect(m.audioStopsAt == 900)
        m.advance(by: 900)
        #expect(m.isFinished)
        #expect(m.counts)
    }

    @Test func veryShortSleepTimerEndsEarlyWithoutCounting() {
        let m = model(minutes: 60, timer: 15)
        m.advance(by: 900)
        #expect(m.isFinished)
        #expect(!m.counts)
    }

    @Test func longerSleepTimerKeepsAudioAfterTheSession() {
        let m = model(minutes: 10, timer: 30)
        #expect(m.endsAt == 600)
        #expect(m.audioStopsAt == 1800)
    }

    @Test func noSleepTimerStopsAudioWithTheSession() {
        let m = model(minutes: 5)
        #expect(m.audioStopsAt == 300)
    }

    @Test func pausedSessionsCanNotBeToggledAfterFinishing() {
        let m = model(minutes: 3)
        m.advance(by: 180)
        m.togglePause()
        #expect(!m.isPaused)
    }

    @Test func calmBreathPattern() {
        let pattern = SessionType.calm.pattern // 4-2-6
        #expect(PlayerModel.breath(at: 0, pattern: pattern).0 == .inhale)
        #expect(PlayerModel.breath(at: 4.5, pattern: pattern).0 == .hold)
        #expect(PlayerModel.breath(at: 7, pattern: pattern).0 == .exhale)
        #expect(PlayerModel.breath(at: 12.1, pattern: pattern).0 == .inhale)
    }

    @Test func boxBreathingHasFourPhases() {
        let pattern = SessionType.breathe.pattern
        #expect(pattern.map(\.seconds) == [4, 4, 4, 4])
        #expect(PlayerModel.breath(at: 13, pattern: pattern).0 == .holdOut)
        #expect(PlayerModel.breath(at: 13, pattern: pattern).1 == 0.92)
    }

    @Test func breathScaleStaysInRange() {
        for t in stride(from: 0.0, to: 40, by: 0.37) {
            let scale = PlayerModel.breath(at: t, pattern: SessionType.sleep.pattern).1
            #expect(scale >= 0.92 && scale <= 1.0)
        }
    }
}

struct PlaceholderSynthTests {
    @Test func loopsAreQuietAndSeamless() {
        let samples = PlaceholderSynth.render(.ocean)
        #expect(samples.count == Int(PlaceholderSynth.sampleRate * PlaceholderSynth.seconds))
        #expect(samples.allSatisfy { abs($0) <= 0.56 })
        // The wrap from the last sample to the first is no bigger than an ordinary step.
        let seam = abs(samples[samples.count - 1] - samples[0])
        #expect(seam < 0.1)
    }

    @Test func everyLayerRenders() {
        for layer in SoundLayer.allCases {
            let s = PlaceholderSynth.render(layer)
            #expect(s.contains { $0 != 0 }, "\(layer) is silent")
        }
    }
}
