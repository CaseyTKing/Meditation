import Foundation
import SwiftData

// SwiftData models (§7.8). Views never touch these directly: `Store` maps them
// to the value types that `AppState` exposes.

@Model
final class SettingsRecord {
    var role: String = Role.unpaired.rawValue
    var reminderOn = false
    var reminderHour = 21
    var reminderMinute = 30
    var letterAlerts = true
    var spatialAudio = true
    var haptics = true
    var sleepTimerMinutes = 30
    var seasonOverride: String?
    var lastSessionType: String = SessionType.calm.rawValue
    var lastMinutes = 10
    var lastSoundRef: String = "preset:fire"
    var hasOnboarded = false

    init() {}
}

@Model
final class CompanionRecord {
    var species: String = Species.cat.rawValue
    var coat: String = "ginger"
    var accessory: String = Accessory.auto.rawValue
    var accessoryColor: String?
    var name: String = "Biscuit"
    var ownedAccessories: [String] = [Accessory.auto.rawValue, Accessory.none.rawValue, Accessory.scarf.rawValue]

    init() {}
}

@Model
final class SessionRecord {
    var id = UUID()
    var type: String = SessionType.calm.rawValue
    var minutes = 10
    var soundRef: String = ""
    var startedAt = Date.now
    var completedSeconds = 0
    var mood: String?

    init(id: UUID, type: SessionType, minutes: Int, soundRef: String, startedAt: Date, completedSeconds: Int) {
        self.id = id
        self.type = type.rawValue
        self.minutes = minutes
        self.soundRef = soundRef
        self.startedAt = startedAt
        self.completedSeconds = completedSeconds
    }
}

@Model
final class SeedTransaction {
    var amount = 0
    var reason: String = SeedReason.session.rawValue
    var date = Date.now

    init(amount: Int, reason: SeedReason, date: Date = .now) {
        self.amount = amount
        self.reason = reason.rawValue
        self.date = date
    }
}

@Model
final class PlacedDecor {
    var id = UUID()
    var kind: String = DecorKind.sunflower.rawValue
    var x = 0.5
    var y = 0.5
    var placedAt = Date.now

    init(id: UUID, kind: DecorKind, x: Double, y: Double, placedAt: Date = .now) {
        self.id = id
        self.kind = kind.rawValue
        self.x = x
        self.y = y
        self.placedAt = placedAt
    }
}

@Model
final class MixRecord {
    var id = UUID()
    var name = ""
    var layers: [MixLayer] = []
    var createdAt = Date.now

    init(id: UUID, name: String, layers: [MixLayer], createdAt: Date) {
        self.id = id
        self.name = name
        self.layers = layers
        self.createdAt = createdAt
    }
}

/// Local mirror of CloudKit letters for offline reading. Photos live in files.
@Model
final class LetterCache {
    var id = UUID()
    /// "inbox" for letters received, "sent" for the writer's own.
    var box = "inbox"
    var title = ""
    var body = ""
    var photoPath: String?
    var seal: String = SealColor.clay.rawValue
    var signOff = "— me"
    var rule: String = DeliveryRule.now.rawValue
    var deliverAt: Date?
    var createdAt = Date.now
    var deliveredAt: Date?
    var readAt: Date?
    var heartedAt: Date?

    init(id: UUID, box: String) {
        self.id = id
        self.box = box
    }
}

extension SoundChoice {
    var ref: String {
        switch self {
        case .preset(let layer): "preset:\(layer.rawValue)"
        case .mix(let id): "mix:\(id.uuidString)"
        }
    }

    init?(ref: String) {
        let parts = ref.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2 else { return nil }
        switch parts[0] {
        case "preset": guard let l = SoundLayer(rawValue: parts[1]) else { return nil }; self = .preset(l)
        case "mix": guard let id = UUID(uuidString: parts[1]) else { return nil }; self = .mix(id)
        default: return nil
        }
    }
}
