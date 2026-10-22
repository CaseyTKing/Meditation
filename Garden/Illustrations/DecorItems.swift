import SwiftUI

enum DecorCategory: String, CaseIterable, Sendable {
    case all, flowers, lights, seasonal

    var title: String { rawValue.capitalized }
}

/// Garden decorations (§4.3 Decorate). Art is on the 48×48 grid from `Decorate.dc.html`;
/// the snowman, tulip and watermelon are new, drawn in the same flat style.
enum DecorKind: String, CaseIterable, Codable, Identifiable, Sendable {
    case sunflower, toadstool, lantern, pond, bench, pumpkin, snowman, tulip, watermelon

    var id: String { rawValue }

    var name: String {
        switch self {
        case .sunflower: "Sunflower"
        case .toadstool: "Toadstool"
        case .lantern: "Lantern"
        case .pond: "Little pond"
        case .bench: "Bench"
        case .pumpkin: "Pumpkin"
        case .snowman: "Snowman"
        case .tulip: "Tulip"
        case .watermelon: "Watermelon"
        }
    }

    var price: Int {
        switch self {
        case .sunflower, .tulip: 3
        case .toadstool: 2
        case .lantern: 5
        case .pond: 12
        case .bench: 8
        case .pumpkin, .watermelon: 4
        case .snowman: 6
        }
    }

    /// The filter chip it appears under besides "All" (nil = All only).
    var category: DecorCategory? {
        switch self {
        case .sunflower, .toadstool: .flowers
        case .lantern: .lights
        case .pond, .bench: nil
        case .pumpkin, .snowman, .tulip, .watermelon: .seasonal
        }
    }

    /// Seasonal items show in the shop only in their season.
    var season: Season? {
        switch self {
        case .pumpkin: .autumn
        case .snowman: .winter
        case .tulip: .spring
        case .watermelon: .summer
        default: nil
        }
    }

    /// The order in the shop grid matches the design.
    static let shopOrder: [DecorKind] = [.sunflower, .lantern, .pond, .pumpkin, .toadstool, .bench,
                                         .snowman, .tulip, .watermelon]

    static let grid = CGRect(x: 0, y: 0, width: 48, height: 48)

    var nodes: [SVGNode] {
        let brown = Color(hex: "#6B4330")
        switch self {
        case .sunflower:
            return [.rect(23, 30, 2.5, 14, .fill(.seedGreen)), .circle(24, 22, 12, .fill(Color(hex: "#F2C14E"))),
                    .circle(24, 22, 5.5, .fill(brown))]
        case .lantern:
            var glass = SVGStyle.fill(Color(hex: "#F6B98A"))
            glass.stroke = .color(brown); glass.lineWidth = 2
            return [.rect(20, 8, 8, 5, rx: 2, .fill(brown)), .rect(15, 13, 18, 24, rx: 5, glass),
                    .rect(22, 37, 4, 7, .fill(brown))]
        case .pond:
            return [.ellipse(24, 30, 19, 9, .fill(Color(hex: "#8FB8D0"))), .ellipse(31, 28, 5, 2.5, .fill(Color(hex: "#9CC487"))),
                    .ellipse(17, 32, 3.5, 1.8, .fill(Color(hex: "#9CC487")))]
        case .pumpkin:
            var rib = SVGStyle.stroke(Color(hex: "#C2612A"), width: 2, cap: .butt)
            rib.lineJoin = .miter
            return [.rect(22, 12, 4, 7, rx: 2, .fill(.seedGreen)), .ellipse(24, 29, 15, 12, .fill(Color(hex: "#E07B39"))),
                    .path("M24 18v22", rib)]
        case .toadstool:
            return [.rect(19, 25, 10, 15, rx: 3, .fill(Color(hex: "#F8E3CC"))), .path("M8 27 Q24 4 40 27 Z", .fill(Color(hex: "#C2574A"))),
                    .circle(18, 19, 2.5, .fill(.white)), .circle(28, 16, 2, .fill(.white)), .circle(32, 23, 2, .fill(.white))]
        case .bench:
            let wood = Color(hex: "#8C5A3C")
            return [.rect(7, 18, 34, 5, rx: 2, .fill(wood)), .rect(7, 27, 34, 5, rx: 2, .fill(wood)),
                    .rect(11, 32, 3, 9, .fill(brown)), .rect(34, 32, 3, 9, .fill(brown))]
        case .snowman:
            var snow = SVGStyle.fill(Color(hex: "#FBFCFD"))
            snow.stroke = .color(Color(hex: "#C9D6E0")); snow.lineWidth = 1.5
            return [.circle(24, 34, 10, snow), .circle(24, 19, 7.5, snow),
                    .rect(17, 23, 14, 4, rx: 2, .fill(.clay)), .rect(26, 24, 4, 9, rx: 2, .fill(.clay)),
                    .circle(21.5, 17.5, 1.3, .fill(.ink)), .circle(26.5, 17.5, 1.3, .fill(.ink)),
                    .polygon([24, 19.5, 31, 21, 24, 22.5], .fill(Color(hex: "#E07B39"))),
                    .circle(24, 31, 1.2, .fill(.ink)), .circle(24, 36, 1.2, .fill(.ink))]
        case .tulip:
            return [.rect(23, 24, 2.5, 20, .fill(.seedGreen)),
                    .path("M24 42 Q 14 38 13 28 Q 21 31 24 38 Z", .fill(Color(hex: "#7DB86A"))),
                    .path("M15 12 L19.5 18 L24 10 L28.5 18 L33 12 Q 34 28 24 28 Q 14 28 15 12 Z", .fill(Color(hex: "#E08FA5"))),
                    .path("M24 10 L28.5 18 L33 12 Q 34 28 24 28 Z", .fill(Color(hex: "#F2B5C4")))]
        case .watermelon:
            return [.path("M5 26 A19 19 0 0 0 43 26 Z", .fill(Color(hex: "#4E9A4A"))),
                    .path("M8 26 A16 16 0 0 0 40 26 Z", .fill(Color(hex: "#F8E3CC"))),
                    .path("M10 26 A14 14 0 0 0 38 26 Z", .fill(Color(hex: "#E8676B"))),
                    .ellipse(17, 31, 1.2, 1.9, .fill(.ink), rotate: -20), .ellipse(24, 34, 1.2, 1.9, .fill(.ink)),
                    .ellipse(31, 31, 1.2, 1.9, .fill(.ink), rotate: 20), .ellipse(24, 29, 1.2, 1.9, .fill(.ink))]
        }
    }

    /// Where the item touches the ground on its 48-grid, and its size in the garden scene.
    var groundY: CGFloat {
        switch self {
        case .pond: 39
        case .watermelon: 45
        case .bench, .pumpkin, .toadstool: 41
        default: 44
        }
    }

    var sceneScale: CGFloat {
        switch self {
        case .pond: 1.5
        case .bench: 1.2
        case .sunflower, .tulip: 1.0
        default: 1.05
        }
    }
}

/// The 48×48 icon for a decor kind.
struct DecorItemView: View {
    var kind: DecorKind

    var body: some View {
        SVGCanvas(viewBox: DecorKind.grid, nodes: kind.nodes)
            .accessibilityLabel(kind.name)
    }
}

#Preview("Decor") {
    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 10) {
        ForEach(DecorKind.shopOrder) { kind in
            DecorItemCard(name: kind.name, price: "\(kind.price) seeds", isSelected: kind == .lantern, action: {}) {
                DecorItemView(kind: kind)
            }
        }
    }
    .padding()
    .background(Color.cream)
}
