import SwiftUI

/// The sealed envelope from `Mailbox.dc.html`, with the seal in the letter's wax colour.
struct EnvelopeView: View {
    var seal: Color = .clay
    var particle: Color = Season.autumn.palette.particle

    var body: some View {
        let edge = SVGStyle.stroke(.lineStrong, width: 2)
        var paper = SVGStyle.fill(.paper)
        paper.stroke = .color(.lineStrong); paper.lineWidth = 2
        var flap = edge
        flap.lineJoin = .round
        let fold = SVGStyle.stroke(.line, width: 2, cap: .butt)
        return SVGCanvas(viewBox: CGRect(x: 0, y: 0, width: 200, height: 140), nodes: [
            .rect(14, 20, 172, 110, rx: 12, paper),
            .path("M16 26 L100 86 L184 26", flap),
            .path("M16 126 L78 72", fold),
            .path("M184 126 L122 72", fold),
            .circle(100, 84, 20, .fill(seal)),
            .path("M100 94s-8-4.8-10-9.4A5.2 5.2 0 0 1 100 78a5.2 5.2 0 0 1 10 6.6c-2 4.6-10 9.4-10 9.4z", .fill(.peach)),
            .ellipse(40, 12, 5, 3, .fill(particle), rotate: 30),
            .ellipse(170, 8, 4, 2.5, .fill(particle), rotate: -25),
        ])
        .aspectRatio(200 / 140, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// The happy companion with two hearts floating above (`Complete.dc.html`).
struct HeartsCompanionView: View {
    var appearance: CompanionAppearance
    var floating = true

    @Environment(\.season) private var season
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !floating || reduceMotion)) { timeline in
            let t = floating && !reduceMotion ? timeline.date.timeIntervalSinceReferenceDate : 0
            let lift = CGFloat(sin(t * 1.6)) * 3
            let hearts: [SVGNode] = [
                .path("M150 318s-9-5.5-11.5-11A6 6 0 0 1 150 300a6 6 0 0 1 11.5 7c-2.5 5.5-11.5 11-11.5 11z",
                      .fill(Color(hex: "#C2574A"))).applying(CGAffineTransform(translationX: 0, y: lift)),
                .path("M192 306s-6-3.6-7.6-7.3A4 4 0 0 1 192 294a4 4 0 0 1 7.6 4.7c-1.6 3.7-7.6 7.3-7.6 7.3z",
                      .fill(Color(hex: "#D9622B"))).applying(CGAffineTransform(translationX: 0, y: -lift)),
            ]
            SVGCanvas(viewBox: CGRect(x: 84, y: 290, width: 180, height: 136),
                      nodes: hearts + CompanionArt.nodes(appearance, pose: .happy, season: season))
        }
        .aspectRatio(180 / 136, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel("\(CompanionArt.accessibilityLabel(appearance, pose: .happy)), with little hearts floating above")
    }
}

/// The 310 pt breathing circle with the sleeping companion inside (`Player.dc.html`).
/// `scale` runs 0.92–1.0 with the breath.
struct BreathingCircle: View {
    var appearance: CompanionAppearance
    var scale: CGFloat
    var reduceMotion = false

    @Environment(\.season) private var season

    var body: some View {
        let peach = Color.peach
        ZStack {
            Circle().fill(peach.opacity(0.07)).frame(width: 304, height: 304)
            Circle().fill(peach.opacity(0.13)).frame(width: 256, height: 256)
            Circle().fill(peach).frame(width: 204, height: 204)
            SVGCanvas(viewBox: CompanionArt.viewBox,
                      nodes: CompanionArt.nodes(appearance, pose: .sleeping, season: season))
                .frame(width: 160, height: 112)
                .offset(y: 1)
        }
        .frame(width: 310, height: 310)
        .scaleEffect(reduceMotion ? 1 : scale)
        // With Reduce Motion the breath is shown as a gentle opacity change instead.
        .opacity(reduceMotion ? 0.75 + 0.25 * Double((scale - 0.92) / 0.08) : 1)
        .accessibilityElement()
        .accessibilityLabel("A breathing circle that grows and shrinks, with \(appearance.name.isEmpty ? "your companion" : appearance.name) asleep inside")
    }
}

#Preview("Small art") {
    VStack(spacing: 20) {
        EnvelopeView(seal: SealColor.blush.color).frame(width: 200)
        HeartsCompanionView(appearance: .defaultCat).frame(width: 270)
        BreathingCircle(appearance: .defaultDog, scale: 1).background(Color.night)
    }
    .padding()
    .background(Color.cream)
}
