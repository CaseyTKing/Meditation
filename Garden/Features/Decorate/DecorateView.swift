import SwiftUI

struct DecorateView: View {
    @Environment(AppState.self) private var app
    @State private var filter: DecorCategory = .all
    @State private var selected: DecorKind?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)

    var body: some View {
        ScreenScroll {
            VStack(alignment: .leading, spacing: 16) {
                ScreenHeader(title: "Decorate", backLabel: "Done") { SeedsBadge(count: app.seedBalance) }

                GardenScene(season: app.season, decorations: app.decorations, companion: app.companion,
                            layout: .compact)
                    .frame(height: 300)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.panel, style: .continuous))

                Text("Drag an item into the garden to place it")
                    .font(FontFamily.nunito(14, .semibold, relativeTo: .footnote))
                    .foregroundStyle(Color.inkMuted)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)

                FlowLayout(spacing: 8) {
                    ForEach(DecorCategory.allCases, id: \.self) { category in
                        Chip(title: category.title, isSelected: filter == category,
                             style: category == .all ? .ink : .clay) { filter = category }
                    }
                }

                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(items) { kind in
                        DecorItemCard(name: kind.name, price: "\(kind.price) seeds", isSelected: selected == kind,
                                      action: { selected = selected == kind ? nil : kind }) {
                            DecorItemView(kind: kind)
                        }
                    }
                }
            }
            .screenPadding()
        }
    }

    /// The shop: seasonal items only in their season, filtered by chip.
    private var items: [DecorKind] {
        DecorKind.shopOrder.filter { kind in
            (kind.season == nil || kind.season == app.season) && (filter == .all || kind.category == filter)
        }
    }
}
