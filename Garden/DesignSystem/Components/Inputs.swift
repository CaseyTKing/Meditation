import SwiftUI

/// A labelled form field: 15 pt ExtraBold label above the control, gap 8.
struct Field<Content: View>: View {
    var label: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.label).foregroundStyle(Color.ink)
            content
        }
    }
}

struct TextFieldBox: View {
    var placeholder: String
    @Binding var text: String
    /// The Send screen variant: height 50, radius 16, padding 16, 16 pt text.
    var compact = false

    var body: some View {
        let radius: CGFloat = compact ? 16 : 18
        // A one-line vertical field: unlike the single-line style it fits Nunito's descenders.
        TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(Color.placeholder), axis: .vertical)
            .lineLimit(1)
            .font(FontFamily.nunito(compact ? 16 : 17, .medium, relativeTo: .body))
            .foregroundStyle(Color.ink)
            .tint(.clay)
            .padding(.horizontal, compact ? 16 : 18)
            .frame(minHeight: compact ? 50 : 52)
            .background(Color.card, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .cardBorder(radius, color: .lineStrong)
    }
}

struct TextAreaBox: View {
    var placeholder: String
    @Binding var text: String
    var lines = 5

    var body: some View {
        TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(Color.placeholder), axis: .vertical)
            .lineLimit(lines, reservesSpace: true)
            .font(.body16)
            .lineHeight(1.45, fontSize: 16)
            .foregroundStyle(Color.ink)
            .tint(.clay)
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .cardBorder(16, color: .lineStrong)
    }
}

/// A slider with a 4 pt track and a 20 pt thumb (the Mixer).
struct SoftSlider: View {
    @Binding var value: Double
    var range: ClosedRange<Double> = 0...100
    var tint: Color = .clay
    var label: String

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let fraction = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
            let x = CGFloat(fraction) * (width - 20)
            ZStack(alignment: .leading) {
                Capsule().fill(Color.sliderTrack).frame(height: 4)
                Capsule().fill(tint).frame(width: x + 10, height: 4)
                Circle().fill(tint).frame(width: 20, height: 20).offset(x: x)
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle().inset(by: -10))
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                let f = min(max(0, (drag.location.x - 10) / max(1, width - 20)), 1)
                value = range.lowerBound + Double(f) * (range.upperBound - range.lowerBound)
            })
        }
        .frame(height: 20)
        .accessibilityElement()
        .accessibilityLabel(label)
        .accessibilityValue("\(Int(value.rounded())) percent")
        .accessibilityAdjustableAction { direction in
            let step = (range.upperBound - range.lowerBound) / 10
            switch direction {
            case .increment: value = min(range.upperBound, value + step)
            case .decrement: value = max(range.lowerBound, value - step)
            @unknown default: break
            }
        }
    }
}
