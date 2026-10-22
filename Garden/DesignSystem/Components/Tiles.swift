import SwiftUI

struct SoundTile: View {
    var icon: Icon
    var title: String
    var fill: Color
    var dark = false
    var isPlaying: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading) {
                HStack {
                    IconView(icon: icon, size: 26)
                    Spacer()
                    if isPlaying {
                        Text("Playing")
                            .font(.microBold)
                            .foregroundStyle(.white)
                            .padding(.vertical, 3)
                            .padding(.horizontal, 10)
                            .background(Color.clay, in: Capsule())
                    }
                }
                Spacer(minLength: 8)
                Text(title).font(.rowTitle).multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(dark ? Color.cream : .ink)
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 116, maxHeight: .infinity, alignment: .leading)
            .background(isPlaying ? Color.peach : fill, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .cardBorder(Radius.card, color: isPlaying ? .clay : .clear, width: 2)
            .contentShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isPlaying ? .isSelected : [])
        .accessibilityValue(isPlaying ? "Playing" : "")
    }
}

struct MixerRow: View {
    var icon: Icon
    var tint: Color
    var title: String
    @Binding var volume: Double

    var body: some View {
        HStack(spacing: 14) {
            IconTile(icon: icon, fill: tint, iconSize: 20)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.label).foregroundStyle(Color.ink)
                SoftSlider(value: $volume, label: "\(title) volume")
            }
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 16)
        .background(Color.card, in: RoundedRectangle(cornerRadius: Radius.row, style: .continuous))
        .cardBorder(Radius.row)
    }
}

/// The Decorate shop card: a 44 pt illustration, name and price.
struct DecorItemCard<Art: View>: View {
    var name: String
    var price: String
    var isSelected: Bool
    var dimmed = false
    var action: () -> Void
    @ViewBuilder var art: Art

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                art.frame(width: 44, height: 44)
                Text(name).font(.chip).foregroundStyle(Color.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                if !price.isEmpty {
                    Text(price).font(FontFamily.nunito(12, .semibold, relativeTo: .caption)).foregroundStyle(Color.inkMuted)
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .cardBorder(18, color: isSelected ? .clay : .line, width: isSelected ? 2 : 1)
            .opacity(dimmed ? 0.55 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// The "+3 seeds for your garden" pill.
struct SuccessPill: View {
    var text: String

    var body: some View {
        HStack(spacing: 6) {
            IconView(icon: .seed, size: 18)
            Text(text).font(.label)
        }
        .foregroundStyle(Color.successText)
        .padding(.vertical, 8)
        .padding(.horizontal, 14)
        .background(Color.successBg, in: Capsule())
    }
}

/// Screen header: back button, title (and optional subtitle), optional trailing view.
struct ScreenHeader<Trailing: View>: View {
    var title: String
    var subtitle: String?
    var backLabel = "Back"
    var showsBack = true
    var onBack: (() -> Void)?
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 12) {
            if showsBack { BackButton(label: backLabel, action: onBack) }
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(.screenTitle).foregroundStyle(Color.ink)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle).font(.caption14).foregroundStyle(Color.inkMuted)
                }
            }
            Spacer(minLength: 0)
            trailing
        }
    }
}

extension ScreenHeader where Trailing == EmptyView {
    init(title: String, subtitle: String? = nil, backLabel: String = "Back", showsBack: Bool = true,
         onBack: (() -> Void)? = nil) {
        self.init(title: title, subtitle: subtitle, backLabel: backLabel, showsBack: showsBack, onBack: onBack) {
            EmptyView()
        }
    }
}
