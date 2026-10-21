import SwiftUI

// A tiny vector model for porting the design's SVG geometry into SwiftUI.
// Only the primitives the designs use are supported: path data, circles,
// ellipses, rounded rects, polygons and text, with an optional rotation.

enum SVGPaint: Equatable, Sendable {
    case none
    case color(Color)
    /// The view's foreground style (SVG `currentColor`).
    case current
}

struct SVGStyle: Equatable, Sendable {
    var fill: SVGPaint = .none
    var stroke: SVGPaint = .none
    var lineWidth: CGFloat = 1
    var lineCap: CGLineCap = .round
    var lineJoin: CGLineJoin = .round
    var dash: [CGFloat] = []
    var opacity: Double = 1
    var fillOpacity: Double = 1

    static func fill(_ color: Color, opacity: Double = 1) -> SVGStyle {
        SVGStyle(fill: .color(color), opacity: opacity)
    }

    static func stroke(_ color: Color, width: CGFloat, cap: CGLineCap = .round) -> SVGStyle {
        SVGStyle(stroke: .color(color), lineWidth: width, lineCap: cap)
    }

    static func currentStroke(width: CGFloat = 2) -> SVGStyle {
        SVGStyle(stroke: .current, lineWidth: width)
    }
}

struct SVGNode: Sendable {
    enum Kind: Sendable {
        case path(Path)
        case text(String, at: CGPoint, size: CGFloat, weight: Font.Weight, family: String)
    }

    var kind: Kind
    var style: SVGStyle
    /// Rotation in degrees about a point, as in `transform="rotate(a x y)"`.
    var rotation: (degrees: Double, center: CGPoint)?

    static func path(_ d: String, _ style: SVGStyle) -> SVGNode {
        SVGNode(kind: .path(SVGPathParser.path(d)), style: style)
    }

    static func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ style: SVGStyle) -> SVGNode {
        SVGNode(kind: .path(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))), style: style)
    }

    static func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ style: SVGStyle, rotate: Double? = nil) -> SVGNode {
        var node = SVGNode(kind: .path(Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))), style: style)
        if let rotate { node.rotation = (rotate, CGPoint(x: cx, y: cy)) }
        return node
    }

    static func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, rx: CGFloat = 0, _ style: SVGStyle,
                     rotate: (Double, CGFloat, CGFloat)? = nil) -> SVGNode {
        let rect = CGRect(x: x, y: y, width: w, height: h)
        let path = rx > 0 ? Path(roundedRect: rect, cornerRadius: rx, style: .circular) : Path(rect)
        var node = SVGNode(kind: .path(path), style: style)
        if let rotate { node.rotation = (rotate.0, CGPoint(x: rotate.1, y: rotate.2)) }
        return node
    }

    static func polygon(_ points: [CGFloat], _ style: SVGStyle) -> SVGNode {
        var path = Path()
        stride(from: 0, to: points.count - 1, by: 2).forEach { i in
            let p = CGPoint(x: points[i], y: points[i + 1])
            i == 0 ? path.move(to: p) : path.addLine(to: p)
        }
        path.closeSubpath()
        return SVGNode(kind: .path(path), style: style)
    }

    static func text(_ string: String, x: CGFloat, y: CGFloat, size: CGFloat, weight: Font.Weight = .semibold,
                     family: String = "Fredoka", _ style: SVGStyle) -> SVGNode {
        SVGNode(kind: .text(string, at: CGPoint(x: x, y: y), size: size, weight: weight, family: family), style: style)
    }

    /// Applies a translate/uniform-scale transform (rotations stay about the moved centre).
    func applying(_ t: CGAffineTransform) -> SVGNode {
        var copy = self
        let scale = sqrt(abs(t.a * t.d - t.b * t.c))
        switch kind {
        case .path(let p): copy.kind = .path(p.applying(t))
        case let .text(s, at, size, weight, family):
            copy.kind = .text(s, at: at.applying(t), size: size * scale, weight: weight, family: family)
        }
        copy.style.lineWidth *= scale
        copy.style.dash = style.dash.map { $0 * scale }
        if let r = rotation { copy.rotation = (r.degrees, r.center.applying(t)) }
        return copy
    }
}

extension Array where Element == SVGNode {
    /// Maps nodes drawn in `from` (a viewBox) into `to`, like a nested `<svg>` with `xMidYMid meet`.
    func placed(from: CGRect, into to: CGRect) -> [SVGNode] {
        let s = Swift.min(to.width / from.width, to.height / from.height)
        let tx = to.minX + (to.width - from.width * s) / 2 - from.minX * s
        let ty = to.minY + (to.height - from.height * s) / 2 - from.minY * s
        let t = CGAffineTransform(a: s, b: 0, c: 0, d: s, tx: tx, ty: ty)
        return map { $0.applying(t) }
    }
}

/// Draws SVG nodes, mapping the `viewBox` into the view's bounds.
struct SVGCanvas: View {
    var viewBox: CGRect
    var nodes: [SVGNode]
    /// `.fit` is `xMidYMid meet`, `.fill` is `xMidYMid slice`.
    var contentMode: ContentMode = .fit

    var body: some View {
        Canvas { context, size in
            SVGRenderer.draw(nodes, viewBox: viewBox, contentMode: contentMode, in: &context, size: size)
        }
    }
}

enum SVGRenderer {
    static func transform(viewBox: CGRect, contentMode: ContentMode, size: CGSize) -> CGAffineTransform {
        let sx = size.width / viewBox.width
        let sy = size.height / viewBox.height
        let s = contentMode == .fit ? min(sx, sy) : max(sx, sy)
        let tx = (size.width - viewBox.width * s) / 2 - viewBox.minX * s
        let ty = (size.height - viewBox.height * s) / 2 - viewBox.minY * s
        return CGAffineTransform(a: s, b: 0, c: 0, d: s, tx: tx, ty: ty)
    }

    static func draw(_ nodes: [SVGNode], viewBox: CGRect, contentMode: ContentMode,
                     in context: inout GraphicsContext, size: CGSize) {
        let t = transform(viewBox: viewBox, contentMode: contentMode, size: size)
        context.concatenate(t)
        for node in nodes { draw(node, in: context) }
    }

    static func draw(_ node: SVGNode, in parent: GraphicsContext) {
        var context = parent
        context.opacity = node.style.opacity
        if let r = node.rotation {
            context.translateBy(x: r.center.x, y: r.center.y)
            context.rotate(by: .degrees(r.degrees))
            context.translateBy(x: -r.center.x, y: -r.center.y)
        }
        switch node.kind {
        case .path(let path):
            if let shading = shading(node.style.fill) {
                var fillContext = context
                fillContext.opacity *= node.style.fillOpacity
                fillContext.fill(path, with: shading)
            }
            if let shading = shading(node.style.stroke) {
                let style = StrokeStyle(lineWidth: node.style.lineWidth, lineCap: node.style.lineCap,
                                        lineJoin: node.style.lineJoin, dash: node.style.dash)
                context.stroke(path, with: shading, style: style)
            }
        case let .text(string, at, size, weight, family):
            guard let shading = shading(node.style.fill) else { return }
            let text = Text(string).font(.custom(fontName(family: family, weight: weight), fixedSize: size))
            // SVG text is positioned by its baseline; Canvas anchors by box.
            var resolved = context.resolve(text)
            resolved.shading = shading
            context.draw(resolved, at: CGPoint(x: at.x, y: at.y + size * 0.15), anchor: .bottomLeading)
        }
    }

    private static func shading(_ paint: SVGPaint) -> GraphicsContext.Shading? {
        switch paint {
        case .none: nil
        case .color(let c): .color(c)
        case .current: .foreground
        }
    }

    private static func fontName(family: String, weight: Font.Weight) -> String {
        switch weight {
        case .bold: "\(family)-Bold"
        case .semibold: "\(family)-SemiBold"
        default: "\(family)-Medium"
        }
    }
}

// MARK: - Path data

enum SVGPathParser {
    /// Parses SVG path data (M L H V Q T C S A Z, absolute and relative).
    static func path(_ d: String) -> Path {
        var tokens = Tokenizer(d)
        var path = Path()
        var current = CGPoint.zero
        var start = CGPoint.zero
        var lastControl: CGPoint?
        var lastCommand: Character = " "
        var command: Character = " "

        while let next = tokens.peek() {
            if case .command(let c) = next {
                command = c
                tokens.advance()
            } else if command == "M" {
                command = "L"
            } else if command == "m" {
                command = "l"
            }
            let relative = command.isLowercase
            func point() -> CGPoint {
                let x = tokens.number(), y = tokens.number()
                return relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
            }

            switch command.uppercased().first! {
            case "M":
                current = point(); start = current
                path.move(to: current)
                lastControl = nil
            case "L":
                current = point(); path.addLine(to: current); lastControl = nil
            case "H":
                let x = tokens.number()
                current.x = relative ? current.x + x : x
                path.addLine(to: current); lastControl = nil
            case "V":
                let y = tokens.number()
                current.y = relative ? current.y + y : y
                path.addLine(to: current); lastControl = nil
            case "Q":
                let c = point(), p = point()
                path.addQuadCurve(to: p, control: c)
                lastControl = c; current = p
            case "T":
                let c = "QqTt".contains(lastCommand) ? reflect(lastControl, about: current) : current
                let p = point()
                path.addQuadCurve(to: p, control: c)
                lastControl = c; current = p
            case "C":
                let c1 = point(), c2 = point(), p = point()
                path.addCurve(to: p, control1: c1, control2: c2)
                lastControl = c2; current = p
            case "S":
                let c1 = "CcSs".contains(lastCommand) ? reflect(lastControl, about: current) : current
                let c2 = point(), p = point()
                path.addCurve(to: p, control1: c1, control2: c2)
                lastControl = c2; current = p
            case "A":
                let rx = tokens.number(), ry = tokens.number(), angle = tokens.number()
                let large = tokens.number() != 0, sweep = tokens.number() != 0
                let p = point()
                addArc(to: &path, from: current, to: p, rx: rx, ry: ry, angle: angle, large: large, sweep: sweep)
                current = p; lastControl = nil
            case "Z":
                path.closeSubpath(); current = start; lastControl = nil
            default:
                tokens.advance()
            }
            lastCommand = command
        }
        return path
    }

    private static func reflect(_ control: CGPoint?, about p: CGPoint) -> CGPoint {
        guard let control else { return p }
        return CGPoint(x: 2 * p.x - control.x, y: 2 * p.y - control.y)
    }

    /// Endpoint-to-centre arc conversion (SVG spec F.6.5), drawn as cubic segments.
    private static func addArc(to path: inout Path, from p0: CGPoint, to p1: CGPoint, rx: CGFloat, ry: CGFloat,
                               angle: CGFloat, large: Bool, sweep: Bool) {
        var rx = abs(rx), ry = abs(ry)
        guard rx > 0, ry > 0, p0 != p1 else { path.addLine(to: p1); return }
        let phi = angle * .pi / 180
        let cosP = cos(phi), sinP = sin(phi)
        let dx = (p0.x - p1.x) / 2, dy = (p0.y - p1.y) / 2
        let x1 = cosP * dx + sinP * dy
        let y1 = -sinP * dx + cosP * dy
        let lambda = (x1 * x1) / (rx * rx) + (y1 * y1) / (ry * ry)
        if lambda > 1 { rx *= sqrt(lambda); ry *= sqrt(lambda) }
        let num = rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1
        let den = rx * rx * y1 * y1 + ry * ry * x1 * x1
        var coef = sqrt(max(0, num / den))
        if large == sweep { coef = -coef }
        let cx1 = coef * rx * y1 / ry
        let cy1 = -coef * ry * x1 / rx
        let cx = cosP * cx1 - sinP * cy1 + (p0.x + p1.x) / 2
        let cy = sinP * cx1 + cosP * cy1 + (p0.y + p1.y) / 2
        func angleOf(_ ux: CGFloat, _ uy: CGFloat, _ vx: CGFloat, _ vy: CGFloat) -> CGFloat {
            let a = atan2(ux * vy - uy * vx, ux * vx + uy * vy)
            return a
        }
        let theta1 = angleOf(1, 0, (x1 - cx1) / rx, (y1 - cy1) / ry)
        var delta = angleOf((x1 - cx1) / rx, (y1 - cy1) / ry, (-x1 - cx1) / rx, (-y1 - cy1) / ry)
        if !sweep && delta > 0 { delta -= 2 * .pi }
        if sweep && delta < 0 { delta += 2 * .pi }

        let segments = max(1, Int(ceil(abs(delta) / (.pi / 2))))
        let step = delta / CGFloat(segments)
        let k = 4.0 / 3.0 * tan(step / 4)
        func pointAt(_ t: CGFloat) -> (CGPoint, CGPoint) {
            let x = rx * cos(t), y = ry * sin(t)
            let p = CGPoint(x: cosP * x - sinP * y + cx, y: sinP * x + cosP * y + cy)
            let ddx = -rx * sin(t), ddy = ry * cos(t)
            let d = CGPoint(x: cosP * ddx - sinP * ddy, y: sinP * ddx + cosP * ddy)
            return (p, d)
        }
        var t = theta1
        for _ in 0..<segments {
            let (a, da) = pointAt(t)
            let (b, db) = pointAt(t + step)
            path.addCurve(to: b,
                          control1: CGPoint(x: a.x + k * da.x, y: a.y + k * da.y),
                          control2: CGPoint(x: b.x - k * db.x, y: b.y - k * db.y))
            t += step
        }
    }

    private struct Tokenizer {
        enum Token { case command(Character), number(CGFloat) }
        private let chars: [Character]
        private var index = 0
        private var pending: Token?

        init(_ s: String) { chars = Array(s) }

        mutating func peek() -> Token? {
            if pending == nil { pending = read() }
            return pending
        }

        mutating func advance() { pending = nil }

        mutating func number() -> CGFloat {
            let token = peek()
            advance()
            if case .number(let n) = token { return n }
            return 0
        }

        private mutating func read() -> Token? {
            while index < chars.count, chars[index] == " " || chars[index] == "," || chars[index].isNewline {
                index += 1
            }
            guard index < chars.count else { return nil }
            let c = chars[index]
            if c.isLetter && c != "e" && c != "E" {
                index += 1
                return .command(c)
            }
            var s = ""
            var seenDot = false, seenExp = false
            if c == "-" || c == "+" { s.append(c); index += 1 }
            while index < chars.count {
                let ch = chars[index]
                if ch.isNumber { s.append(ch) }
                else if ch == "." && !seenDot && !seenExp { seenDot = true; s.append(ch) }
                else if (ch == "e" || ch == "E") && !seenExp {
                    seenExp = true; s.append(ch)
                    if index + 1 < chars.count, chars[index + 1] == "-" || chars[index + 1] == "+" {
                        index += 1; s.append(chars[index])
                    }
                } else { break }
                index += 1
            }
            return .number(CGFloat(Double(s) ?? 0))
        }
    }
}
