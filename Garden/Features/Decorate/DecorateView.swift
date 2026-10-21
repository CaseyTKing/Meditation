import SwiftUI

struct DecorateView: View {
    @Environment(AppState.self) private var app
    @State private var filter: DecorCategory = .all
    @State private var selected: DecorKind?
    @State private var message: String?
    @State private var shakes: [DecorKind: Int] = [:]
    @State private var bought = 0
    @State private var removed = 0

    /// A card being dragged towards the garden (global coordinates).
    @State private var cardDrag: (kind: DecorKind, location: CGPoint)?
    /// A placed item being moved (normalised ground position).
    @State private var itemDrag: (id: UUID, x: Double, y: Double)?
    @State private var panelFrame: CGRect = .zero

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)
    private let layout = GardenLayout.compact

    var body: some View {
        ScreenScroll {
            VStack(alignment: .leading, spacing: 16) {
                ScreenHeader(title: "Decorate", backLabel: "Done") { SeedsBadge(count: app.seedBalance) }
                panel
                Text(message ?? (selected != nil ? "Tap the garden to place it" : "Drag an item into the garden to place it"))
                    .font(FontFamily.nunito(14, .semibold, relativeTo: .footnote))
                    .foregroundStyle(message != nil ? Color.clay : .inkMuted)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                    .animation(.easeInOut(duration: 0.2), value: message)
                    .accessibilityAddTraits(.updatesFrequently)

                FlowLayout(spacing: 8) {
                    ForEach(DecorCategory.allCases, id: \.self) { category in
                        Chip(title: category.title, isSelected: filter == category,
                             style: category == .all ? .ink : .clay) { filter = category }
                    }
                }

                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(items) { kind in card(kind) }
                }
            }
            .screenPadding()
        }
        .overlay { dragGhost }
        .sensoryFeedback(.success, trigger: bought) { _, _ in app.settings.haptics }
        .sensoryFeedback(.impact(weight: .medium), trigger: removed) { _, _ in app.settings.haptics }
        .sensoryFeedback(.selection, trigger: selected) { _, _ in app.settings.haptics }
    }

    // MARK: Garden panel

    private var panel: some View {
        GardenScene(season: app.season, decorations: shownDecorations, companion: app.companion, layout: .compact)
            .frame(height: 300)
            .clipShape(RoundedRectangle(cornerRadius: Radius.panel, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
                    .strokeBorder(Color.clay, style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                    .opacity(dropTargeted ? 1 : 0)
            }
            .overlay {
                GeometryReader { proxy in
                    let t = transform(proxy.size)
                    // Tap to place the selected item.
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { location in
                            guard let kind = selected else { return }
                            place(kind, at: location.applying(t.inverted()))
                        }
                    ForEach(app.decorations) { item in
                        placedHandle(item, transform: t)
                    }
                }
                .coordinateSpace(.named("panel"))
            }
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { panelFrame = $0 }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Garden preview")
    }

    /// An invisible handle over each placed item: drag to move, long-press to remove.
    private func placedHandle(_ item: SceneDecor, transform t: CGAffineTransform) -> some View {
        let shown = itemDrag?.id == item.id ? SceneDecor(id: item.id, kind: item.kind, x: itemDrag!.x, y: itemDrag!.y) : item
        let foot = layout.point(for: shown).applying(t)
        let size = 48 * item.kind.sceneScale * t.a
        return Color.clear
            .frame(width: max(44, size), height: max(44, size))
            .contentShape(Rectangle())
            .position(x: foot.x, y: foot.y - size * 0.4)
            .gesture(DragGesture(minimumDistance: 4, coordinateSpace: .named("panel"))
                .onChanged { drag in
                    let p = CGPoint(x: drag.location.x, y: drag.location.y + size * 0.4).applying(t.inverted())
                    let n = layout.normalised(p)
                    itemDrag = (item.id, n.x, n.y)
                }
                .onEnded { _ in
                    if let d = itemDrag { app.moveDecor(d.id, x: d.x, y: d.y) }
                    itemDrag = nil
                })
            .simultaneousGesture(LongPressGesture(minimumDuration: 0.6, maximumDistance: 6).onEnded { _ in
                remove(item)
            })
            .accessibilityElement()
            .accessibilityLabel(item.kind.name)
            .accessibilityHint("Drag to move. Long-press to remove.")
            .accessibilityAction(named: "Remove and get \(SeedRules.refund(for: item.kind)) seeds back") { remove(item) }
    }

    private var shownDecorations: [SceneDecor] {
        var items = app.decorations
        if let d = itemDrag, let i = items.firstIndex(where: { $0.id == d.id }) {
            items[i].x = d.x
            items[i].y = d.y
        }
        return items
    }

    private var dropTargeted: Bool {
        guard let drag = cardDrag else { return selected != nil }
        return panelFrame.contains(drag.location)
    }

    private func transform(_ size: CGSize) -> CGAffineTransform {
        SVGRenderer.transform(viewBox: layout.viewBox, contentMode: .fill, size: size)
    }

    // MARK: Shop cards

    private func card(_ kind: DecorKind) -> some View {
        DecorItemCard(name: kind.name, price: "\(kind.price) seeds", isSelected: selected == kind,
                      action: { select(kind) }) {
            DecorItemView(kind: kind)
        }
        .modifier(ShakeEffect(shakes: CGFloat(shakes[kind, default: 0])))
        .opacity(cardDrag?.kind == kind ? 0.5 : 1)
        // A short press picks the item up, so ordinary swipes still scroll.
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.15)
                .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .global))
                .onChanged { value in
                    if case .second(true, let drag?) = value { cardDrag = (kind, drag.location) }
                }
                .onEnded { value in
                    defer { cardDrag = nil }
                    guard case .second(true, let drag?) = value, panelFrame.contains(drag.location) else { return }
                    let local = CGPoint(x: drag.location.x - panelFrame.minX, y: drag.location.y - panelFrame.minY)
                    place(kind, at: local.applying(transform(panelFrame.size).inverted()))
                }
        )
        .accessibilityHint(selected == kind ? "Selected. Tap the garden to place it." : "Select, then tap the garden to place it.")
    }

    @ViewBuilder private var dragGhost: some View {
        if let drag = cardDrag {
            GeometryReader { proxy in
                let origin = proxy.frame(in: .global).origin
                DecorItemView(kind: drag.kind)
                    .frame(width: 56, height: 56)
                    .position(x: drag.location.x - origin.x, y: drag.location.y - origin.y - 30)
                    .allowsHitTesting(false)
            }
            .ignoresSafeArea()
        }
    }

    /// The shop: seasonal items only in their season, filtered by chip.
    private var items: [DecorKind] {
        DecorKind.shopOrder.filter { kind in
            (kind.season == nil || kind.season == app.season) && (filter == .all || kind.category == filter)
        }
    }

    // MARK: Actions

    private func select(_ kind: DecorKind) {
        message = nil
        if selected == kind { selected = nil; return }
        guard canAfford(kind) else { return }
        selected = kind
    }

    private func canAfford(_ kind: DecorKind) -> Bool {
        guard app.seedBalance >= kind.price else {
            message = "You need \(kind.price - app.seedBalance) more seeds"
            withAnimation(.linear(duration: 0.4)) { shakes[kind, default: 0] += 1 }
            return false
        }
        return true
    }

    /// Buys and places at a point in scene units. Items always land on the ground.
    private func place(_ kind: DecorKind, at scenePoint: CGPoint) {
        guard canAfford(kind) else { return }
        guard app.decorations.count < SeedRules.maxDecorations else {
            message = "The garden is full. Long-press an item to make room"
            return
        }
        let n = layout.normalised(scenePoint)
        if app.buyDecor(kind, x: n.x, y: n.y) {
            bought += 1
            selected = nil
            message = nil
        }
    }

    private func remove(_ item: SceneDecor) {
        let refund = SeedRules.refund(for: item.kind)
        withAnimation(.easeOut(duration: 0.2)) { app.removeDecor(item.id) }
        removed += 1
        app.show(refund > 0 ? "\(item.kind.name) removed · +\(refund) seeds" : "\(item.kind.name) removed")
    }
}
