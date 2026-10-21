import SwiftUI

struct SeedsBadge: View {
    var count: Int

    var body: some View {
        HStack(spacing: 6) {
            IconView(icon: .seed, size: 18).foregroundStyle(Color.seedGreen)
            Text("\(count) seeds").font(.label).foregroundStyle(Color.ink)
                .contentTransition(.numericText())
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 14)
        .background(Color.card, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.line, lineWidth: 1))
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) seeds")
    }
}

struct Badge: View {
    var text: String

    var body: some View {
        Text(text)
            .font(FontFamily.nunito(13, .heavy, relativeTo: .caption))
            .foregroundStyle(.white)
            .padding(.vertical, 6)
            .padding(.horizontal, 12)
            .background(Color.clay, in: Capsule())
    }
}

/// A 40×40 icon tile: rounded square (radius 14) or a circle on Home.
struct IconTile: View {
    var icon: Icon
    var fill: Color
    var size: CGFloat = 40
    var iconSize: CGFloat = 22
    var radius: CGFloat = 14
    var circular = false

    var body: some View {
        IconView(icon: icon, size: iconSize)
            .foregroundStyle(Color.ink)
            .frame(width: size, height: size)
            .background {
                if circular {
                    Circle().fill(fill)
                } else {
                    RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill)
                }
            }
    }
}

struct Chevron: View {
    var body: some View {
        IconView(icon: .chevron, size: 20).foregroundStyle(Color.inkMuted)
    }
}

struct ListRow<Leading: View, Trailing: View>: View {
    var title: String
    var subtitle: String?
    var padding = EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16)
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 12) {
            leading
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.rowTitle).foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if let subtitle {
                    Text(subtitle).font(.caption14).foregroundStyle(Color.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            trailing
        }
        .padding(padding)
        .background(Color.card, in: RoundedRectangle(cornerRadius: Radius.row, style: .continuous))
        .cardBorder(Radius.row)
        .contentShape(RoundedRectangle(cornerRadius: Radius.row, style: .continuous))
    }
}

extension ListRow where Leading == IconTile, Trailing == Chevron {
    init(icon: Icon, iconBg: Color, circular: Bool = false, title: String, subtitle: String? = nil) {
        self.init(title: title, subtitle: subtitle, leading: {
            IconTile(icon: icon, fill: iconBg, circular: circular)
        }, trailing: { Chevron() })
    }
}

/// The custom 52×32 toggle: clay when on, a 26 pt white thumb inset 3 pt.
struct GardenToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            configuration.label.frame(maxWidth: .infinity, alignment: .leading)
            Capsule()
                .fill(configuration.isOn ? Color.clay : Color.lineStrong)
                .frame(width: 52, height: 32)
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    Circle().fill(.white).frame(width: 26, height: 26).padding(3)
                }
                .animation(.spring(duration: 0.25), value: configuration.isOn)
                .frame(minHeight: 44)
        }
        .contentShape(Rectangle())
        .onTapGesture { configuration.isOn.toggle() }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(configuration.isOn ? "On" : "Off")
        .accessibilityAction { configuration.isOn.toggle() }
    }
}

/// The label half of a toggle or nav row: title over subtitle.
struct RowLabel: View {
    var title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.rowTitle).foregroundStyle(Color.ink)
            if let subtitle {
                Text(subtitle).font(.caption14).foregroundStyle(Color.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct ToggleRow: View {
    var title: String
    var subtitle: String?
    @Binding var isOn: Bool
    /// Rows inside a grouped card have no border of their own.
    var standalone = true

    var body: some View {
        Toggle(isOn: $isOn) { RowLabel(title: title, subtitle: subtitle) }
            .toggleStyle(GardenToggleStyle())
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .modifier(StandaloneCard(enabled: standalone))
    }
}

private struct StandaloneCard: ViewModifier {
    var enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            content
                .background(Color.card, in: RoundedRectangle(cornerRadius: Radius.row, style: .continuous))
                .cardBorder(Radius.row)
        } else {
            content
        }
    }
}

/// The 1 pt sand line between rows in a `GroupedCard`.
struct CardDivider: View {
    var body: some View {
        Rectangle().fill(Color.sand).frame(height: 1)
    }
}

/// A white card holding rows separated by `CardDivider`s (Settings).
struct GroupedCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) { content }
        .background(Color.card, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .cardBorder(Radius.card)
        .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
}

/// A nav row inside a card: title, trailing value and chevron.
struct ValueRow: View {
    var title: String
    var value: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(title).font(.rowTitle).foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(value).font(FontFamily.nunito(15, .bold, relativeTo: .subheadline)).foregroundStyle(Color.inkMuted)
                Chevron()
            }
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
    }
}
