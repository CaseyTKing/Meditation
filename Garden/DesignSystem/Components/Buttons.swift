import SwiftUI

/// A soft press: a slight dim and shrink, no shadows.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressableStyle {
    static var pressable: PressableStyle { PressableStyle() }
}

struct PrimaryButton: View {
    var title: String
    var icon: Icon?
    var tint: Color = .clay
    var action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if let icon { IconView(icon: icon, size: 22) }
                Text(title).font(.buttonPrimary)
            }
            .foregroundStyle(isEnabled ? Color.white : .inkMuted)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 60)
            .background(isEnabled ? tint : .sand, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.pressable)
    }
}

struct SecondaryButton: View {
    var title: String
    var fill: Color = .sand
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.rowTitle)
                .foregroundStyle(Color.ink)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(fill, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.pressable)
    }
}

struct GardenActionButton: View {
    var icon: Icon
    var title: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                IconView(icon: icon, size: 20)
                Text(title).font(.rowTitle)
            }
            .foregroundStyle(Color.ink)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Color.sand, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.pressable)
    }
}

/// A 44 pt round icon button. The default is the sand back button.
struct CircleIconButton: View {
    var icon: Icon
    var label: String
    var size: CGFloat = 44
    var iconSize: CGFloat = 22
    var fill: Color = .sand
    var tint: Color = .ink
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            IconView(icon: icon, size: iconSize)
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .background(fill, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(label)
    }
}

struct BackButton: View {
    var label: String = "Back"
    var action: (() -> Void)?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        CircleIconButton(icon: .back, label: label) {
            if let action { action() } else { dismiss() }
        }
    }
}

struct DashedAddButton: View {
    var title: String
    var icon: Icon = .plus
    /// The Send screen variant: height 56, radius 16, 15 pt text.
    var compact = false
    var action: () -> Void

    var body: some View {
        let radius: CGFloat = compact ? 16 : 20
        Button(action: action) {
            HStack(spacing: 8) {
                IconView(icon: icon, size: 20)
                Text(title).font(compact ? .label : .rowTitle)
            }
            .foregroundStyle(Color.clay)
            .frame(maxWidth: .infinity, minHeight: compact ? 56 : 52)
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Color.lineStrong, style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
            )
            .contentShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        }
        .buttonStyle(.pressable)
    }
}

/// A short horizontal shake; animate `shakes` up by 1 to play it once.
struct ShakeEffect: GeometryEffect {
    var shakes: CGFloat
    var amount: CGFloat = 7

    var animatableData: CGFloat {
        get { shakes }
        set { shakes = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: amount * sin(shakes * .pi * 4), y: 0))
    }
}
