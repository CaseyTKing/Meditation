import SwiftUI

/// A decoration to draw: kind plus a normalised (0–1) position within the ground area.
struct SceneDecor: Identifiable, Equatable, Sendable {
    var id: UUID
    var kind: DecorKind
    var x: Double
    var y: Double
}

/// Scene geometry in design units. `.home` is the 350×460 canvas from `Main.dc.html`;
/// `.compact` is the 350×300 Decorate preview from `Decorate.dc.html`.
enum GardenLayout: Sendable {
    case home, compact

    var viewBox: CGRect {
        self == .home ? CGRect(x: 0, y: 0, width: 350, height: 460) : CGRect(x: 0, y: 0, width: 350, height: 300)
    }

    /// Where decorations may stand (their ground point). Never in the sky.
    var ground: CGRect {
        self == .home ? CGRect(x: 14, y: 350, width: 322, height: 98) : CGRect(x: 14, y: 220, width: 322, height: 72)
    }

    /// Maps companion-canvas coordinates into the scene.
    var companionTransform: CGAffineTransform {
        switch self {
        case .home:
            return .identity // The companion canvas shares the scene's coordinates.
        case .compact:
            // <svg x="96" y="200" width="150" height="94" viewBox="84 320 180 106">
            let s: CGFloat = 150 / 180
            let ty = 200 + (94 - 106 * s) / 2
            return CGAffineTransform(a: s, b: 0, c: 0, d: s, tx: 96 - 84 * s, ty: ty - 320 * s)
        }
    }

    /// The companion's tappable area in scene units.
    var companionRect: CGRect {
        CGRect(x: 92, y: 318, width: 172, height: 104).applying(companionTransform)
    }

    var mailboxRect: CGRect { CGRect(x: 262, y: 252, width: 80, height: 124) }

    func point(for decor: SceneDecor) -> CGPoint {
        CGPoint(x: ground.minX + decor.x * ground.width, y: ground.minY + decor.y * ground.height)
    }

    func normalised(_ p: CGPoint) -> (x: Double, y: Double) {
        (min(max(0, (p.x - ground.minX) / ground.width), 1), min(max(0, (p.y - ground.minY) / ground.height), 1))
    }
}

enum GardenArt {
    static func background(_ c: SeasonPalette, layout: GardenLayout, hasUnreadLetter: Bool) -> [SVGNode] {
        switch layout {
        case .home:
            var n: [SVGNode] = [
                .rect(0, 0, 350, 460, .fill(c.sky)),
                .circle(278, 74, 28, .fill(c.sun)),
                .path("M0 290 Q 95 235 185 272 T 350 252 V460 H0 Z", .fill(c.hillFar)),
                .path("M0 336 Q 130 304 350 330 V460 H0 Z", .fill(c.ground)),
                .rect(50, 190, 18, 160, rx: 6, .fill(c.trunk)),
                .circle(26, 206, 32, .fill(c.leafDark)),
                .circle(94, 204, 36, .fill(c.leafDark)),
                .circle(59, 178, 50, .fill(c.leaf)),
                .circle(62, 140, 30, .fill(c.leaf)),
                .rect(288, 300, 9, 72, rx: 3, .fill(c.trunk)),
            ]
            if hasUnreadLetter {
                var letter = SVGStyle.fill(.white)
                letter.stroke = .color(.lineStrong); letter.lineWidth = 1.5
                n.append(.rect(276, 258, 24, 16, rx: 2, letter, rotate: (-10, 288, 266)))
            }
            var box = SVGStyle.fill(Color(hex: "#F7EFE6"))
            box.stroke = .color(c.trunk); box.lineWidth = 2.5
            n += [
                .rect(266, 268, 52, 36, rx: 16, box),
                .rect(318, 262, 4, 28, rx: 2, .fill(c.accent)),
                .rect(318, 262, 18, 11, rx: 2, .fill(c.accent)),
                .circle(226, 394, 17, .fill(c.decor)),
                .rect(223, 373, 5, 8, rx: 2, .fill(c.leafDark)),
                .circle(254, 402, 11, .fill(c.decor)),
                .rect(252, 388, 4, 6, rx: 2, .fill(c.leafDark)),
                .circle(70, 402, 13, .fill(c.decor)),
            ]
            return n
        case .compact:
            return [
                .rect(0, 0, 350, 300, .fill(c.sky)),
                .circle(290, 50, 22, .fill(c.sun)),
                .path("M0 170 Q 95 125 185 155 T 350 140 V300 H0 Z", .fill(c.hillFar)),
                .path("M0 210 Q 130 184 350 205 V300 H0 Z", .fill(c.ground)),
                .rect(44, 96, 16, 130, rx: 6, .fill(c.trunk)),
                .circle(22, 110, 28, .fill(c.leafDark)),
                .circle(82, 108, 30, .fill(c.leafDark)),
                .circle(52, 86, 42, .fill(c.leaf)),
                .circle(60, 268, 12, .fill(c.decor)),
                .rect(58, 252, 4, 6, rx: 2, .fill(c.leafDark)),
            ]
        }
    }

    /// The six particles from the design: (x, y, rx, ry, rotation).
    static let particles: [(CGFloat, CGFloat, CGFloat, CGFloat, Double)] = [
        (110, 92, 5, 3, 30), (200, 142, 5, 3, -20), (302, 182, 5, 3, 45),
        (160, 62, 4, 2.5, 10), (236, 226, 5, 3, -35), (128, 250, 4, 2.5, 60),
    ]

    /// Particle positions at time `t` (seconds). Autumn leaves tumble down, winter snow
    /// drifts down slowly, spring petals float sideways, summer motes rise.
    static func particleNodes(_ season: Season, color: Color, t: Double?, height: CGFloat) -> [SVGNode] {
        particles.enumerated().map { i, p in
            var (x, y, rot) = (p.0, p.1, p.4)
            if let t {
                let phase = Double(i) * 1.7
                let speed: Double = switch season {
                case .autumn: 14
                case .winter: 9
                case .spring: 7
                case .summer: -4
                }
                let span = Double(height) * 0.62
                let travel = (Double(p.1) + t * speed * (1 + Double(i % 3) * 0.25))
                    .truncatingRemainder(dividingBy: span)
                y = CGFloat(travel < 0 ? travel + span : travel)
                let sway = season == .spring ? 14.0 : 7.0
                x = p.0 + CGFloat(sin(t * 0.6 + phase) * sway)
                rot = p.4 + (season == .autumn ? t * 40 : sin(t + phase) * 20)
            }
            return SVGNode.ellipse(x, y, p.2, p.3, .fill(color), rotate: rot)
        }
    }

    static func decorNodes(_ items: [SceneDecor], layout: GardenLayout) -> [SVGNode] {
        items.sorted { $0.y < $1.y }.flatMap { item in
            let p = layout.point(for: item)
            let s = item.kind.sceneScale
            let t = CGAffineTransform(a: s, b: 0, c: 0, d: s, tx: p.x - 24 * s, ty: p.y - item.kind.groundY * s)
            return item.kind.nodes.map { $0.applying(t) }
        }
    }
}

/// The seasonal garden with the companion. Fills its frame (aspect-fill, centred).
struct GardenScene: View {
    var season: Season
    var decorations: [SceneDecor] = []
    var companion: CompanionAppearance
    var hasUnreadLetter = false
    var layout: GardenLayout = .home
    /// Set to animate the companion waking (happy face + bounce).
    var wakeDate: Date?
    var animated = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let motion = animated && !reduceMotion
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !motion && wakeDate == nil)) { timeline in
            let now = timeline.date
            let t = motion ? now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 100_000) : nil
            Canvas { context, size in
                draw(in: &context, size: size, t: t, now: now, motion: motion)
            }
        }
        .clipped()
        .accessibilityElement()
        .accessibilityLabel(accessibilityText)
    }

    private var awake: Bool {
        guard let wakeDate else { return false }
        return Date.now.timeIntervalSince(wakeDate) < 1.6
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, t: Double?, now: Date, motion: Bool) {
        let palette = season.palette
        let vb = layout.viewBox
        context.concatenate(SVGRenderer.transform(viewBox: vb, contentMode: .fill, size: size))

        GardenArt.background(palette, layout: layout, hasUnreadLetter: hasUnreadLetter).forEach {
            SVGRenderer.draw($0, in: context)
        }
        if layout == .home {
            GardenArt.particleNodes(season, color: palette.particle, t: t, height: vb.height).forEach {
                SVGRenderer.draw($0, in: context)
            }
        }

        // Decorations behind the companion's cushion line draw first.
        let cushionLine = layout.companionRect.maxY - 10
        let behind = decorations.filter { layout.point(for: $0).y < cushionLine }
        let front = decorations.filter { layout.point(for: $0).y >= cushionLine }
        GardenArt.decorNodes(behind, layout: layout).forEach { SVGRenderer.draw($0, in: context) }

        // Companion, with a little bounce when woken.
        let elapsed = wakeDate.map { now.timeIntervalSince($0) } ?? .infinity
        let isAwake = elapsed < 1.6
        let bounce: CGFloat = motion && elapsed < 0.7 ? -CGFloat(abs(sin(elapsed / 0.7 * .pi * 2))) * 7 : 0
        var companionContext = context
        companionContext.translateBy(x: 0, y: bounce)
        CompanionArt.nodes(companion, pose: isAwake ? .happy : .sleeping, season: season)
            .map { $0.applying(layout.companionTransform) }
            .forEach { SVGRenderer.draw($0, in: companionContext) }

        GardenArt.decorNodes(front, layout: layout).forEach { SVGRenderer.draw($0, in: context) }

        if layout == .home && !isAwake {
            let float = t.map { CGFloat(sin($0 * 1.2)) * 3 } ?? 0
            let zOpacity = t.map { 0.4 + 0.15 * sin($0 * 1.2) } ?? 0.55
            let z = SVGStyle.fill(.ink, opacity: zOpacity)
            SVGRenderer.draw(.text("z", x: 102, y: 322 + float, size: 16, z), in: context)
            SVGRenderer.draw(.text("Z", x: 88, y: 302 - float, size: 22, z), in: context)
        }
    }

    private var accessibilityText: String {
        var parts = [CompanionArt.accessibilityLabel(companion, pose: awake ? .happy : .sleeping),
                     "in a \(season.rawValue) garden"]
        if !decorations.isEmpty {
            let names = decorations.map { $0.kind.name.lowercased() }
            parts.append("with \(ListFormatter.localizedString(byJoining: names))")
        }
        if hasUnreadLetter { parts.append("A letter is sticking out of the mailbox") }
        return parts.joined(separator: ", ")
    }
}

#Preview("Garden scenes") {
    let decor = [SceneDecor(id: UUID(), kind: .lantern, x: 0.88, y: 0.25),
                 SceneDecor(id: UUID(), kind: .pumpkin, x: 0.12, y: 0.7)]
    ScrollView {
        VStack(spacing: 16) {
            ForEach(Season.allCases) { season in
                GardenScene(season: season, decorations: decor, companion: .defaultCat, hasUnreadLetter: true)
                    .frame(height: 460)
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                GardenScene(season: season, decorations: decor, companion: .defaultDog, layout: .compact)
                    .frame(height: 300)
                    .clipShape(RoundedRectangle(cornerRadius: 28))
            }
        }
        .padding()
    }
    .background(Color.cream)
}
