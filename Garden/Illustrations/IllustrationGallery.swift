import SwiftUI

/// Every season × companion × coat × face × accessory, plus decor and small art.
struct IllustrationGallery: View {
    var section: Section = .all

    enum Section: String { case all, scenes, companions, accessories, decor }

    private let poses: [(Pose, String)] = [(.sleeping, "sleeping"), (.awake, "awake"), (.happy, "happy")]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if section == .all || section == .scenes { scenes }
                if section == .all || section == .companions { companions }
                if section == .all || section == .accessories { accessories }
                if section == .all || section == .decor { decor }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .background(Color.cream)
    }

    private var scenes: some View {
        let decor = [SceneDecor(id: UUID(), kind: .lantern, x: 0.9, y: 0.3),
                     SceneDecor(id: UUID(), kind: .sunflower, x: 0.05, y: 0.75)]
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible())], spacing: 8) {
            ForEach(Season.allCases) { season in
                GardenScene(season: season, decorations: decor, companion: .defaultCat, hasUnreadLetter: true,
                            animated: false)
                    .frame(height: 230)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            }
            ForEach(Season.allCases.map { "compact-\($0.rawValue)" }, id: \.self) { id in
                let season = Season(rawValue: String(id.dropFirst(8)))!
                GardenScene(season: season, decorations: decor, companion: .defaultDog, layout: .compact,
                            animated: false)
                    .frame(height: 150)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            }
        }
    }

    private var companions: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(companionCells, id: \.title) { item in
                cell(item.title) {
                    CompanionView(appearance: CompanionAppearance(species: item.species, coat: item.coat,
                                                                  accessory: .none, accessoryColor: nil,
                                                                  name: "Biscuit"), pose: item.pose)
                }
            }
        }
    }

    private var accessories: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Season.allCases) { season in
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(Species.allCases.flatMap { sp in Accessory.allCases.map { "\(sp.rawValue)|\($0.rawValue)" } },
                            id: \.self) { id in
                        let parts = id.split(separator: "|").map(String.init)
                        let species = Species(rawValue: parts[0])!, acc = Accessory(rawValue: parts[1])!
                        cell("\(season.rawValue) \(species.rawValue) · \(acc.rawValue)") {
                            CompanionView(appearance: CompanionAppearance(
                                species: species, coat: species == .cat ? "grey-tabby" : "cream-golden",
                                accessory: acc, accessoryColor: nil, name: "Honey"))
                        }
                    }
                }
                .environment(\.season, season)
            }
        }
    }

    private var decor: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(DecorKind.shopOrder) { kind in
                    DecorItemCard(name: kind.name, price: "\(kind.price) seeds", isSelected: false, action: {}) {
                        DecorItemView(kind: kind)
                    }
                }
            }
            HStack {
                EnvelopeView().frame(width: 150)
                HeartsCompanionView(appearance: .defaultDog, floating: false).frame(width: 170)
            }
            BreathingCircle(appearance: .defaultCat, scale: 1)
                .frame(maxWidth: .infinity)
                .background(Color.night, in: RoundedRectangle(cornerRadius: 20))
        }
    }

    private var companionCells: [(title: String, species: Species, coat: String, pose: Pose)] {
        Species.allCases.flatMap { species in
            CoatOption.options(for: species).flatMap { coat in
                poses.map { pose, label in ("\(coat.id) · \(label)", species, coat.id, pose) }
            }
        }
    }

    private func cell(_ title: String, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(spacing: 2) {
            content()
            Text(title).font(.micro).foregroundStyle(Color.inkMuted).lineLimit(1).minimumScaleFactor(0.6)
        }
        .padding(4)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 12))
    }
}

#Preview("Illustrations") {
    IllustrationGallery()
}
