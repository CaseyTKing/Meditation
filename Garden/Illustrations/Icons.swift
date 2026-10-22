import SwiftUI

/// Icons from §3.4: SF Symbols where a close match exists, custom SVG otherwise.
enum Icon: String, CaseIterable, Sendable {
    case back, chevron, close, seed, lotus, sounds, decorate, mail, mailOpen, sleep, breathe
    case rain, fire, forest, ocean, leaves, crickets, wind, purr, snoring
    case play, pause, plus, photo, heart, gear

    var symbol: String? {
        switch self {
        case .back: "chevron.left"
        case .chevron: "chevron.right"
        case .close: "xmark"
        case .mail: "envelope"
        case .mailOpen: "envelope.open"
        case .sleep, .crickets: "moon"
        case .breathe, .wind: "wind"
        case .rain: "cloud.rain"
        case .fire: "flame"
        case .forest: "tree"
        case .ocean: "water.waves"
        case .leaves: "leaf"
        case .play: "play.fill"
        case .pause: "pause.fill"
        case .plus: "plus"
        case .photo: "photo"
        case .heart: "heart.fill"
        case .gear: "gearshape"
        case .snoring: "zzz"
        case .seed, .lotus, .sounds, .decorate, .purr: nil
        }
    }

    /// Custom icons, drawn on the 24×24 grid used by the designs.
    var nodes: [SVGNode] {
        let s = SVGStyle.currentStroke()
        switch self {
        case .seed:
            return [.path("M12 21v-8", s), .path("M12 13c0-4 3-7 7-7 0 4-3 7-7 7z", s),
                    .path("M12 15c0-3-2.5-5.5-6-5.5 0 3 2.5 5.5 6 5.5z", s)]
        case .lotus:
            return [.path("M12 20c-4 0-8-2-9-6 3 0 6 1 9 4 3-3 6-4 9-4-1 4-5 6-9 6z", s),
                    .path("M12 18c-2-2-3-5-3-8 1-2 2-4 3-6 1 2 2 4 3 6 0 3-1 6-3 8z", s)]
        case .sounds:
            return ["M3 12h2", "M7 8v8", "M11 5v14", "M15 9v6", "M19 11v2"].map { .path($0, s) }
        case .decorate:
            return [.circle(12, 9, 2.5, s), .path("M12 6.5c0-2 1-3.5 2.5-3.5S17 4.5 15.5 7", s),
                    .path("M9.5 9c-2 0-3.5-1-3.5-2.5S7.5 4 9.5 5.5", s),
                    .path("M14.5 9c2 0 3.5 1 3.5 2.5s-1.5 2.5-3.5 1", s),
                    .path("M12 11.5V21", s), .path("M12 17c-2-2-4-2-5-1", s)]
        case .purr:
            return [.circle(12, 13, 7, s), .path("M8 7L6 3", s), .path("M16 7l2-4", s), .path("M9.5 15q2.5 2 5 0", s)]
        default:
            return []
        }
    }
}

struct IconView: View {
    var icon: Icon
    var size: CGFloat = 22
    var weight: Font.Weight = .semibold

    var body: some View {
        Group {
            if let symbol = icon.symbol {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.82, weight: weight))
            } else {
                SVGCanvas(viewBox: CGRect(x: 0, y: 0, width: 24, height: 24), nodes: icon.nodes)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

#Preview("Icons") {
    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 16) {
        ForEach(Icon.allCases, id: \.self) { icon in
            VStack(spacing: 4) {
                IconView(icon: icon, size: 26)
                Text(icon.rawValue).font(.micro)
            }
        }
    }
    .foregroundStyle(Color.ink)
    .padding()
    .background(Color.cream)
}
