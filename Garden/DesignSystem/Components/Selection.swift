import SwiftUI

struct Chip: View {
    enum Style { case clay, ink }

    var title: String
    var isSelected: Bool
    var style: Style = .clay
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.chip)
                .foregroundStyle(isSelected ? (style == .ink ? Color.cream : .white) : Color.ink)
                .padding(.horizontal, 14)
                .frame(minHeight: 40)
                .background(isSelected ? (style == .ink ? Color.ink : .clay) : Color.card, in: Capsule())
                .overlay(Capsule().strokeBorder(isSelected ? .clear : Color.line, lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct MoodChip: View {
    var title: String
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.moodChip)
                .foregroundStyle(isSelected ? .white : Color.ink)
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .background(isSelected ? Color.clay : .card, in: Capsule())
                .overlay(Capsule().strokeBorder(isSelected ? .clear : Color.line, lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A sand track with equal segments; the selected one is white.
struct SegmentedPill<Value: Hashable>: View {
    var options: [(value: Value, title: String)]
    @Binding var selection: Value

    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.value) { option in
                let selected = option.value == selection
                Button {
                    withAnimation(.spring(duration: 0.3)) { selection = option.value }
                } label: {
                    Text(option.title)
                        .font(.label)
                        .foregroundStyle(selected ? Color.ink : .inkMuted)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background {
                            if selected {
                                Capsule().fill(.white).matchedGeometryEffect(id: "segment", in: namespace)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Color.sand, in: Capsule())
    }
}

/// The session-type card: icon tile, title and subtitle.
struct OptionCard: View {
    var icon: Icon
    var tint: Color
    var title: String
    var subtitle: String
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                IconTile(icon: icon, fill: tint, size: 48, iconSize: 24, radius: 16)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.optionTitle).foregroundStyle(Color.ink)
                    Text(subtitle).font(.caption14).foregroundStyle(Color.inkMuted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(16)
            .background(Color.card, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .cardBorder(Radius.card, color: isSelected ? .clay : .line, width: isSelected ? 2 : 1)
            .contentShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A filled-when-selected tile: the length options (48 tall, radius 16, 15 pt)
/// and the arrival options (46 tall, radius 14, 14 pt Bold).
struct SelectTile: View {
    enum Kind { case length, arrival }

    var title: String
    var isSelected: Bool
    var kind: Kind = .length
    var action: () -> Void

    var body: some View {
        let radius: CGFloat = kind == .length ? 16 : 14
        Button(action: action) {
            Text(title)
                .font(kind == .length ? .label : FontFamily.nunito(14, .bold, relativeTo: .footnote))
                .foregroundStyle(isSelected ? .white : Color.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 6)
                .padding(.vertical, kind == .length ? 0 : 8)
                .frame(maxWidth: .infinity, minHeight: kind == .length ? 48 : 46, maxHeight: .infinity)
                .background(isSelected ? Color.clay : .card, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
                .cardBorder(radius, color: isSelected ? .clear : .line)
                .contentShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct LengthOptions: View {
    var values: [Int] = [3, 5, 10, 15, 20]
    @Binding var selection: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(values, id: \.self) { value in
                SelectTile(title: "\(value)", isSelected: value == selection) { selection = value }
                    .accessibilityLabel("\(value) minutes")
            }
        }
    }
}

struct SealSwatch: View {
    var color: Color
    var isSelected: Bool
    var label: String
    var size: CGFloat = 36
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(color)
                .frame(width: size, height: size)
                .overlay {
                    if isSelected {
                        Circle().strokeBorder(Color.cream, lineWidth: 3)
                        Circle().stroke(Color.ink, lineWidth: 2).padding(-2)
                    }
                }
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
