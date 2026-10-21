import SwiftUI

enum CompanionArt {
    /// The shared companion canvas, `viewBox="84 300 180 126"`.
    static let viewBox = CGRect(x: 84, y: 300, width: 180, height: 126)

    static func nodes(_ appearance: CompanionAppearance, pose: Pose, season: Season,
                      accessory override: Accessory? = nil, cushion: Color? = nil) -> [SVGNode] {
        let palette = season.palette
        let accessory = (override ?? appearance.accessory).resolved(for: season)
        let color = appearance.accessoryColor.map { Color(hex: $0) } ?? palette.accent
        let cushion = cushion ?? palette.cushion
        switch appearance.species {
        case .cat:
            let coat = CatCoat.all.first { $0.id == appearance.coat } ?? CatCoat.all[0]
            return CatArt.nodes(coat: coat, pose: pose, accessory: accessory, accessoryColor: color, cushion: cushion)
        case .dog:
            let coat = DogCoat.all.first { $0.id == appearance.coat } ?? DogCoat.all[0]
            return DogArt.nodes(coat: coat, pose: pose, accessory: accessory, accessoryColor: color, cushion: cushion)
        }
    }

    /// "Biscuit, your ginger cat, is asleep on a cushion".
    static func accessibilityLabel(_ appearance: CompanionAppearance, pose: Pose) -> String {
        let coat = CoatOption.name(of: appearance.coat, species: appearance.species).lowercased()
        let animal = appearance.species == .cat ? "cat" : "dog"
        let name = appearance.name.isEmpty ? "Your companion" : appearance.name
        let state = switch pose {
        case .sleeping: "is asleep on a cushion"
        case .awake: "is awake on a cushion"
        case .happy: "is happy on a cushion"
        }
        return "\(name), your \(coat) \(animal), \(state)"
    }
}

/// The companion on its cushion: the 180×126 canvas.
struct CompanionView: View {
    var appearance: CompanionAppearance
    var pose: Pose = .sleeping
    /// Overrides the appearance's accessory (e.g. shop previews).
    var accessory: Accessory?

    @Environment(\.season) private var season

    var body: some View {
        SVGCanvas(viewBox: CompanionArt.viewBox,
                  nodes: CompanionArt.nodes(appearance, pose: pose, season: season, accessory: accessory))
            .aspectRatio(180 / 126, contentMode: .fit)
            .accessibilityElement()
            .accessibilityLabel(CompanionArt.accessibilityLabel(appearance, pose: pose))
            .accessibilityAddTraits(.isImage)
    }
}

#Preview("Companion gallery") {
    let poses: [(Pose, String)] = [(.sleeping, "sleeping"), (.awake, "awake"), (.happy, "happy")]
    ScrollView {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(Season.allCases) { season in
                Text(season.title).font(.sectionTitle)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                    ForEach(Species.allCases, id: \.self) { species in
                        ForEach(CoatOption.options(for: species)) { coat in
                            ForEach(poses, id: \.1) { pose, label in
                                VStack(spacing: 2) {
                                    CompanionView(appearance: CompanionAppearance(
                                        species: species, coat: coat.id, accessory: .auto, accessoryColor: nil,
                                        name: "Biscuit"), pose: pose)
                                    Text("\(coat.id) · \(label)").font(.micro)
                                }
                            }
                        }
                    }
                    ForEach(Species.allCases, id: \.self) { species in
                        ForEach(Accessory.allCases, id: \.self) { acc in
                            VStack(spacing: 2) {
                                CompanionView(appearance: CompanionAppearance(
                                    species: species, coat: species.defaultCoat, accessory: acc,
                                    accessoryColor: nil, name: "Honey"))
                                Text("\(species.rawValue) · \(acc.rawValue)").font(.micro)
                            }
                        }
                    }
                }
                .environment(\.season, season)
            }
        }
        .padding()
    }
    .background(Color.cream)
}
