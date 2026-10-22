import Foundation

/// Copy that depends on the companion's species (§6.5), kept in `Localizable.xcstrings`.
enum Copy {
    static func welcomeTitle(_ s: Species) -> String {
        s == .cat ? String(localized: "species.welcome.cat", defaultValue: "Hello, I'm your garden cat")
                  : String(localized: "species.welcome.dog", defaultValue: "Hello, I'm your garden pup")
    }

    static func nameLabel(_ s: Species) -> String {
        s == .cat ? String(localized: "species.nameLabel.cat", defaultValue: "Cat's name")
                  : String(localized: "species.nameLabel.dog", defaultValue: "Dog's name")
    }

    static func namePlaceholder(_ s: Species) -> String {
        s == .cat ? String(localized: "species.placeholder.cat", defaultValue: "Biscuit")
                  : String(localized: "species.placeholder.dog", defaultValue: "Honey")
    }

    static func breathesWithYou(_ s: Species) -> String {
        s == .cat ? String(localized: "species.breathes.cat", defaultValue: "The cat breathes with you")
                  : String(localized: "species.breathes.dog", defaultValue: "The pup breathes with you")
    }

    static func companionNameRow(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? "Name" : "\(trimmed)'s name"
    }
}
