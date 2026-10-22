import SwiftUI

/// Ported from `cat()` and `face()` in `design/pets/pets.py`.
enum CatArt {
    static let ink = Color.ink

    static func nodes(coat c: CatCoat, pose: Pose, accessory: Accessory, accessoryColor: Color,
                      cushion: Color) -> [SVGNode] {
        let tail = "M214 392 Q 252 388 240 366 Q 230 354 214 364"
        func outlined(_ fill: Color) -> SVGStyle {
            var s = SVGStyle.fill(fill)
            if let o = c.outline { s.stroke = .color(o); s.lineWidth = 1.5 }
            return s
        }

        var n: [SVGNode] = [.ellipse(172, 402, 80, 20, .fill(cushion))]
        if let o = c.outline { n.append(.path(tail, .stroke(o, width: 15))) }
        n.append(.path(tail, .stroke(c.base, width: 12)))
        n.append(.ellipse(180, 376, 54, 30, outlined(c.base)))

        if case let .calico(a, b) = c.patch {
            n += [.ellipse(196, 364, 18, 12, .fill(a)), .ellipse(168, 358, 10, 8, .fill(b)),
                  .path("M216 392 Q 252 388 240 366", .stroke(a, width: 12))]
        }
        if let stripe = c.stripe {
            n += ["M172 350 q6 10 0 20", "M192 349 q6 10 0 20", "M211 355 q5 8 0 16"].map {
                .path($0, .stroke(stripe, width: 5))
            }
        }
        if case .tuxedo = c.patch { n.append(.ellipse(152, 388, 16, 10, .fill(Color(hex: "#F7F1EA")))) }

        n += [.polygon([113, 354, 117, 328, 135, 346], .fill(c.base)),
              .polygon([139, 344, 155, 326, 157, 352], .fill(c.base)),
              .polygon([118, 348, 120, 336, 129, 345], .fill(c.innerEar)),
              .polygon([144, 343, 152, 334, 153, 348], .fill(c.innerEar)),
              .circle(135, 368, 26, outlined(c.base))]
        if case let .calico(a, _) = c.patch { n.append(.ellipse(147, 354, 10, 8, .fill(a))) }
        n.append(.ellipse(134, 379, 12, 8, .fill(c.muzzle)))
        n += CompanionFace.nodes(species: .cat, pose: pose, ink: c.faceInk ?? ink)
        n.append(.polygon([131, 374, 137, 374, 134, 378], .fill(c.nose)))
        n += AccessoryArt.nodes(species: .cat, accessory: accessory, color: accessoryColor)

        let paws: Color = if case .tuxedo = c.patch { Color(hex: "#F7F1EA") } else { c.muzzle }
        n += [.ellipse(160, 402, 12, 7, .fill(paws)), .ellipse(184, 404, 12, 7, .fill(paws))]
        return n
    }
}

enum CompanionFace {
    static func nodes(species: Species, pose: Pose, ink: Color) -> [SVGNode] {
        let (l, r, y): (CGFloat, CGFloat, CGFloat) = species == .cat ? (119, 139, 366) : (119, 137, 362)
        let line = SVGStyle.stroke(ink, width: 2.2)
        var n: [SVGNode]
        switch pose {
        case .sleeping:
            n = [.path("M\(l) \(y) q5 4 10 0", line), .path("M\(r) \(y) q5 4 10 0", line)]
        case .happy:
            n = [.path("M\(l) \(y + 2) q5 -4 10 0", line), .path("M\(r) \(y + 2) q5 -4 10 0", line)]
        case .awake:
            n = [.circle(l + 5, y, 3.4, .fill(ink)), .circle(r + 5, y, 3.4, .fill(ink)),
                 .circle(l + 6, y - 1, 1, .fill(.white)), .circle(r + 6, y - 1, 1, .fill(.white))]
        }
        if pose != .sleeping {
            if species == .cat {
                n.append(.path("M130 380 q4 3 8 0", .stroke(ink, width: 1.6)))
            } else {
                var tongue = SVGStyle.fill(Color(hex: "#E58A8F"))
                tongue.stroke = .color(Color(hex: "#C2574A"))
                tongue.lineWidth = 1
                n.append(.path("M110 382 q3 7 7 1", tongue))
            }
        }
        return n
    }
}
