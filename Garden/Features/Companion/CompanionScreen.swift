import SwiftUI

/// The Companion screen (§6.4), in Decorate's visual language.
struct CompanionScreen: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var draft: CompanionAppearance = .defaultCat
    @State private var loaded = false
    @State private var happyUntil: Date?
    @State private var shakes: [Accessory: Int] = [:]
    @State private var message: String?
    var onBuy: (Accessory) -> Bool = { _ in false }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)

    var body: some View {
        ScreenScroll {
            VStack(alignment: .leading, spacing: 16) {
                ScreenHeader(title: "Companion") { SeedsBadge(count: app.seedBalance) }

                Button { happyUntil = .now.addingTimeInterval(1.6) } label: {
                    TimelineView(.periodic(from: .now, by: 0.2)) { timeline in
                        let happy = (happyUntil ?? .distantPast) > timeline.date
                        CompanionView(appearance: draft, pose: happy ? .happy : .awake)
                            .frame(width: 280, height: 196)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 260)
                    .background(Color.peach, in: RoundedRectangle(cornerRadius: Radius.panel, style: .continuous))
                }
                .buttonStyle(.pressable)
                .accessibilityHint("Tap to say hello")

                Field(label: "Name") {
                    TextFieldBox(placeholder: Copy.namePlaceholder(draft.species), text: $draft.name)
                        .textInputAutocapitalization(.words)
                }

                section("Friend") {
                    SegmentedPill(options: Species.allCases.map { ($0, $0.title) }, selection: Binding(
                        get: { draft.species },
                        set: { s in
                            guard s != draft.species else { return }
                            draft.species = s
                            draft.coat = s.defaultCoat
                        }))
                }

                section("Coat") {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(CoatOption.options(for: draft.species)) { coat in
                            DecorItemCard(name: coat.name, price: "", isSelected: draft.coat == coat.id,
                                          action: { draft.coat = coat.id }) {
                                CompanionView(appearance: draft(coat: coat.id), pose: .sleeping, accessory: Accessory.none)
                                    .frame(width: 64, height: 44)
                            }
                        }
                    }
                }

                section("Accessories") {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(Accessory.allCases, id: \.self) { acc in
                            DecorItemCard(name: acc == .auto ? "Auto" : acc.title, price: priceText(acc),
                                          isSelected: draft.accessory == acc,
                                          action: { choose(acc) }) {
                                CompanionView(appearance: draft, pose: .sleeping, accessory: acc)
                                    .frame(width: 64, height: 44)
                            }
                            .modifier(ShakeEffect(shakes: CGFloat(shakes[acc, default: 0])))
                        }
                    }
                    if let message {
                        Text(message).font(.caption14).foregroundStyle(Color.clay)
                    }
                }

                section("Colour") {
                    HStack(spacing: 6) {
                        ForEach(SealColor.allCases) { color in
                            SealSwatch(color: color.color, isSelected: draft.accessoryColor == color.hex,
                                       label: color.label) { draft.accessoryColor = color.hex }
                        }
                        Chip(title: "Season", isSelected: draft.accessoryColor == nil) { draft.accessoryColor = nil }
                    }
                }

                PrimaryButton(title: "Save") { save() }
                    .disabled(draft.name.trimmingCharacters(in: .whitespaces).isEmpty)
                    .padding(.top, 4)
            }
            .screenPadding()
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            draft = app.companion
        }
        .sensoryFeedback(.selection, trigger: draft) { _, _ in app.settings.haptics }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.sectionTitle).foregroundStyle(Color.ink)
            content()
        }
    }

    private func draft(coat: String) -> CompanionAppearance {
        var a = draft
        a.coat = coat
        return a
    }

    private func priceText(_ acc: Accessory) -> String {
        if app.ownedAccessories.contains(acc) || acc.price == 0 {
            return acc == .auto ? "Seasonal" : "Owned"
        }
        return "\(acc.price) seeds"
    }

    private func choose(_ acc: Accessory) {
        message = nil
        if app.ownedAccessories.contains(acc) || acc.price == 0 {
            draft.accessory = acc
        } else if onBuy(acc) {
            draft.accessory = acc
        } else {
            message = "You need \(acc.price - app.seedBalance) more seeds"
            withAnimation(.linear(duration: 0.4)) { shakes[acc, default: 0] += 1 }
        }
    }

    private func save() {
        draft.name = draft.name.trimmingCharacters(in: .whitespaces)
        app.companion = draft
        dismiss()
    }
}
