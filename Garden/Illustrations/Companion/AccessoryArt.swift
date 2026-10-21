import SwiftUI

/// Ported from `accessory()` in `design/pets/pets.py`. Expects a resolved accessory (not `.auto`).
enum AccessoryArt {
    static func nodes(species: Species, accessory: Accessory, color: Color) -> [SVGNode] {
        let cat = species == .cat
        let fill = SVGStyle.fill(color)
        switch accessory {
        case .none, .auto:
            return []
        case .scarf:
            return cat
                ? [.path("M112 386 Q 134 400 160 388 L160 396 Q 134 408 112 394 Z", fill),
                   .rect(148, 392, 10, 20, rx: 3, fill)]
                : [.path("M122 388 Q 146 400 170 389 L170 397 Q 146 409 122 396 Z", fill),
                   .rect(158, 394, 10, 18, rx: 3, fill)]
        case .bandana:
            return [.path(cat ? "M114 388 Q 136 398 158 389 L 144 408 Z" : "M126 389 Q 150 398 170 390 L 158 410 Z", fill)]
        case .beanie:
            let band = SVGStyle.fill(.cream, opacity: 0.9)
            return cat
                ? [.path("M111 352 Q 113 326 136 324 Q 158 326 160 350 Z", fill),
                   .rect(109, 346, 53, 8, rx: 4, band), .circle(136, 322, 6, .fill(.cream))]
                : [.path("M114 352 Q 116 326 140 324 Q 164 326 166 350 Z", fill),
                   .rect(112, 346, 56, 8, rx: 4, band), .circle(140, 322, 6, .fill(.cream))]
        case .flowerCrown:
            // The crown keeps its own flower colours.
            let x0: CGFloat = cat ? 116 : 120
            var n: [SVGNode] = [.path("M\(x0) 346 Q \(x0 + 20) 334 \(x0 + 40) 343", .stroke(.seedGreen, width: 2.5))]
            let flowers: [(CGFloat, CGFloat, String)] = [(0, 0, "#F2B5C4"), (10, -6, "#F7D35E"), (20, -8, "#FFFFFF"),
                                                         (30, -6, "#F2B5C4"), (40, -2, "#F7D35E")]
            for (dx, dy, hex) in flowers {
                n.append(.circle(x0 + dx, 346 + dy, 4.2, .fill(Color(hex: hex))))
                n.append(.circle(x0 + dx, 346 + dy, 1.4, .fill(Color(hex: "#E8A060"))))
            }
            return n
        case .bow:
            let (x, y): (CGFloat, CGFloat) = cat ? (153, 340) : (124, 344)
            return [.path("M\(x) \(y) l-9 -6 v12 z", fill), .path("M\(x) \(y) l9 -6 v12 z", fill),
                    .circle(x, y, 3, fill)]
        }
    }
}
