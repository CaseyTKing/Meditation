import Foundation

enum Species: String, Codable, CaseIterable, Sendable {
    case cat, dog

    var defaultCoat: String { self == .cat ? "ginger" : "cream-golden" }
    var title: String { self == .cat ? "Cat" : "Dog" }
}

enum Pose: Sendable {
    case sleeping, awake, happy
}

enum Accessory: String, Codable, CaseIterable, Sendable {
    case auto, none, scarf, bandana, beanie, bow
    case flowerCrown = "flower-crown" // matches the id in pets.py

    /// The item `.auto` resolves to in each season.
    static func seasonal(_ season: Season) -> Accessory {
        switch season {
        case .autumn: .scarf
        case .winter: .beanie
        case .spring: .flowerCrown
        case .summer: .bandana
        }
    }

    func resolved(for season: Season) -> Accessory {
        self == .auto ? .seasonal(season) : self
    }

    var title: String {
        switch self {
        case .auto: "Auto"
        case .none: "None"
        case .scarf: "Scarf"
        case .bandana: "Bandana"
        case .beanie: "Beanie"
        case .bow: "Bow"
        case .flowerCrown: "Flower crown"
        }
    }

    var price: Int {
        switch self {
        case .auto, .none, .scarf: 0
        case .bandana, .bow: 3
        case .beanie: 4
        case .flowerCrown: 5
        }
    }
}

struct CompanionAppearance: Codable, Equatable, Sendable {
    var species: Species
    var coat: String            // id from the coat tables
    var accessory: Accessory    // .auto follows the season
    var accessoryColor: String? // hex; nil = season accent
    var name: String

    static let defaultCat = CompanionAppearance(species: .cat, coat: "ginger", accessory: .auto,
                                                accessoryColor: nil, name: "Biscuit")
    static let defaultDog = CompanionAppearance(species: .dog, coat: "cream-golden", accessory: .auto,
                                                accessoryColor: nil, name: "Honey")
}
