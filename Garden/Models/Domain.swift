import SwiftUI

enum SessionType: String, Codable, CaseIterable, Sendable {
    case calm, sleep, breathe

    var title: String { rawValue.capitalized }

    func subtitle(_ species: Species) -> String {
        switch self {
        case .calm: "Settle a busy mind"
        case .sleep: species == .cat
            ? String(localized: "species.sleep.cat", defaultValue: "Drift off with the cat")
            : String(localized: "species.sleep.dog", defaultValue: "Drift off with the pup")
        case .breathe: "Slow breaths, nothing else"
        }
    }

    var icon: Icon {
        switch self {
        case .calm: .lotus
        case .sleep: .sleep
        case .breathe: .breathe
        }
    }

    var tint: Color {
        switch self {
        case .calm: .peach
        case .sleep: .lavender
        case .breathe: .sage
        }
    }

    /// "Lovely. 10 calm minutes." / sleepy / slow.
    var adjective: String {
        switch self {
        case .calm: "calm"
        case .sleep: "sleepy"
        case .breathe: "slow"
        }
    }

    /// Breath pattern in seconds: in, hold, out, hold.
    var pattern: [(phase: BreathPhase, seconds: Double)] {
        switch self {
        case .calm: [(.inhale, 4), (.hold, 2), (.exhale, 6)]
        case .sleep: [(.inhale, 4), (.hold, 7), (.exhale, 8)]
        case .breathe: [(.inhale, 4), (.hold, 4), (.exhale, 4), (.holdOut, 4)]
        }
    }
}

enum BreathPhase: Sendable {
    case inhale, hold, exhale, holdOut

    var prompt: String {
        switch self {
        case .inhale: "Breathe in…"
        case .hold, .holdOut: "Hold…"
        case .exhale: "Breathe out…"
        }
    }
}

enum Mood: String, Codable, CaseIterable, Sendable {
    case sleepy, calm, lighter, same, restless

    var title: String {
        switch self {
        case .sleepy: "Sleepy"
        case .calm: "Calm"
        case .lighter: "Lighter"
        case .same: "The same"
        case .restless: "Still restless"
        }
    }
}

/// A sound layer: one seamless loop at `Resources/Audio/{id}.m4a`.
enum SoundLayer: String, Codable, CaseIterable, Identifiable, Sendable {
    case rain, fire, forest, ocean, leaves, crickets, purr, wind, snoring

    var id: String { rawValue }

    /// The six presets, in grid order.
    static let presets: [SoundLayer] = [.rain, .fire, .forest, .ocean, .leaves, .crickets]

    /// Layers offered in the mixer; the purr becomes snoring for a dog.
    static func mixable(for species: Species) -> [SoundLayer] {
        [.rain, .fire, .forest, .ocean, .leaves, .crickets, species == .cat ? .purr : .snoring, .wind]
    }

    var presetTitle: String {
        switch self {
        case .rain: "Rain on the window"
        case .fire: "Crackling fire"
        case .forest: "Autumn forest"
        case .ocean: "Ocean waves"
        case .leaves: "Crunchy leaves"
        case .crickets: "Night crickets"
        default: layerTitle
        }
    }

    var layerTitle: String {
        switch self {
        case .rain: "Rain"
        case .fire: "Crackling fire"
        case .forest: "Forest"
        case .ocean: "Ocean waves"
        case .leaves: "Crunchy leaves"
        case .crickets: "Crickets"
        case .purr: String(localized: "species.purr.cat", defaultValue: "Cat purring")
        case .wind: "Soft wind"
        case .snoring: String(localized: "species.purr.dog", defaultValue: "Soft snoring")
        }
    }

    /// Short names for mix subtitles ("Rain · Fire · Cat purring").
    var shortTitle: String {
        switch self {
        case .fire: "Fire"
        case .ocean: "Ocean"
        case .leaves: "Leaves"
        default: layerTitle
        }
    }

    var icon: Icon {
        switch self {
        case .rain: .rain
        case .fire: .fire
        case .forest: .forest
        case .ocean: .ocean
        case .leaves: .leaves
        case .crickets: .crickets
        case .purr: .purr
        case .wind: .wind
        case .snoring: .snoring
        }
    }

    var tile: Color {
        switch self {
        case .rain: .rainTile
        case .fire: .peach
        case .forest: .sage
        case .ocean: .oceanTile
        case .leaves, .purr, .snoring: .leavesTile
        case .crickets: .ink
        case .wind: .successBg
        }
    }

    /// Default volume (0–100) when added to a new mix.
    var defaultVolume: Double {
        switch self {
        case .rain: 70
        case .fire: 45
        case .purr, .snoring: 30
        case .wind: 20
        default: 50
        }
    }
}

struct MixLayer: Codable, Equatable, Hashable, Sendable {
    var layer: SoundLayer
    var volume: Double // 0–100
}

struct SoundMix: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var name: String
    var layers: [MixLayer]
    var createdAt = Date.now

    var subtitle: String { layers.map(\.layer.shortTitle).joined(separator: " · ") }
}

/// What plays during a session: a single preset or a saved mix.
enum SoundChoice: Codable, Equatable, Hashable, Sendable {
    case preset(SoundLayer)
    case mix(UUID)
}

enum DeliveryRule: String, Codable, CaseIterable, Sendable {
    case now, afterNextSession, bedtime, date

    var title: String {
        switch self {
        case .now: "Right now"
        case .afterNextSession: "After her next session"
        case .bedtime: "Tonight at bedtime"
        case .date: "Pick a date"
        }
    }
}

struct Letter: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var title: String
    var body: String
    var photo: Data?
    var seal: SealColor = .clay
    var signOff = "— me"
    var rule: DeliveryRule = .now
    var deliverAt: Date?
    var createdAt = Date.now
    var deliveredAt: Date?
    var readAt: Date?
    var heartedAt: Date?

    var isDelivered: Bool { deliveredAt != nil }
    var isUnread: Bool { deliveredAt != nil && readAt == nil }

    /// The Open letter caption.
    var arrivalCaption: String {
        switch rule {
        case .afterNextSession: return "Arrived after your session"
        case .bedtime: return "Arrived at bedtime"
        case .now, .date:
            let date = deliveredAt ?? createdAt
            return "Arrived \(date.formatted(.dateTime.weekday(.wide).day().month(.wide)))"
        }
    }
}

enum RelativeDay {
    /// "Today", "Yesterday", "2 days ago", "Last week", "3 weeks ago", then a date.
    static func string(for date: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date),
                                           to: calendar.startOfDay(for: now)).day ?? 0
        switch days {
        case ..<1: return "Today"
        case 1: return "Yesterday"
        case 2..<7: return "\(days) days ago"
        case 7..<14: return "Last week"
        case 14..<35: return "\(days / 7) weeks ago"
        default: return date.formatted(.dateTime.day().month(.wide))
        }
    }
}
