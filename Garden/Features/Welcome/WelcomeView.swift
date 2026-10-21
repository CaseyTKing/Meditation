import SwiftUI

struct WelcomeView: View {
    @Environment(AppState.self) private var app
    @State private var appearance = CompanionAppearance.defaultCat
    @State private var name = ""
    @State private var reminders = true
    var onFinish: () -> Void = {}

    var body: some View {
        ScreenScroll {
            VStack(alignment: .leading, spacing: 24) {
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(Color.peach)
                    .frame(height: 300)
                    .overlay {
                        ZStack {
                            CompanionView(appearance: displayed, pose: .awake)
                            // Two seasonal leaves drifting by, as in the mock.
                            SVGCanvas(viewBox: CompanionArt.viewBox, nodes: [
                                .ellipse(230, 318, 5, 3, .fill(app.season.palette.particle), rotate: 30),
                                .ellipse(102, 330, 4, 2.5, .fill(app.season.palette.particle), rotate: -20),
                            ])
                            .accessibilityHidden(true)
                        }
                        .frame(width: 280, height: 196)
                        .animation(.spring(duration: 0.35), value: appearance)
                    }

                VStack(alignment: .leading, spacing: 8) {
                    Text(Copy.welcomeTitle(appearance.species)).font(.displayTitle)
                        .lineHeight(1.15, fontSize: 30)
                        .foregroundStyle(Color.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text("Give me a name and I'll keep you company while you breathe.")
                        .font(.body16).lineHeight(1.45, fontSize: 16)
                        .foregroundStyle(Color.inkMuted)
                }

                CompanionPicker(appearance: $appearance)

                Field(label: Copy.nameLabel(appearance.species)) {
                    TextFieldBox(placeholder: Copy.namePlaceholder(appearance.species), text: $name)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.done)
                }

                ToggleRow(title: "Gentle reminders", subtitle: "A nudge to breathe, and a ping when a letter arrives",
                          isOn: $reminders)

                Spacer(minLength: 0)

                PrimaryButton(title: "Let's begin") { finish() }
            }
            .screenPadding(side: Spacing.welcomeSide)
        }
    }

    /// The live preview uses the typed name for VoiceOver.
    private var displayed: CompanionAppearance {
        var a = appearance
        a.name = name.isEmpty ? Copy.namePlaceholder(a.species) : name
        return a
    }

    private func finish() {
        var final = appearance
        final.name = name.trimmingCharacters(in: .whitespaces).isEmpty
            ? Copy.namePlaceholder(appearance.species) : name.trimmingCharacters(in: .whitespaces)
        app.companion = final
        app.settings.reminderOn = reminders
        app.hasOnboarded = true
        onFinish()
    }
}

/// Cat/Dog pill and a row of 44 pt coat swatches (§6.3).
struct CompanionPicker: View {
    @Binding var appearance: CompanionAppearance

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SegmentedPill(options: Species.allCases.map { ($0, $0.title) }, selection: Binding(
                get: { appearance.species },
                set: { species in
                    guard species != appearance.species else { return }
                    appearance.species = species
                    appearance.coat = species.defaultCoat
                }))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(CoatOption.options(for: appearance.species)) { coat in
                        SealSwatch(color: coat.swatch, isSelected: coat.id == appearance.coat, label: coat.name,
                                   size: 44) {
                            appearance.coat = coat.id
                        }
                        .overlay { CoatSwatchDetail(coat: coat.id).allowsHitTesting(false) }
                    }
                }
                .padding(4)
            }
            .padding(-4)
        }
    }
}

/// Light coats get an edge on cream; patched coats get a hint of their patches so
/// they don't look identical to the plain coat with the same base colour.
struct CoatSwatchDetail: View {
    var coat: String

    var body: some View {
        ZStack {
            switch coat {
            case "calico":
                Circle().fill(Color(hex: "#E8A060")).frame(width: 14, height: 14).offset(x: -7, y: -6)
                Circle().fill(Color(hex: "#3E3633")).frame(width: 10, height: 10).offset(x: 8, y: 6)
            case "tuxedo":
                Ellipse().fill(Color(hex: "#F7F1EA")).frame(width: 18, height: 12).offset(y: 10)
            default:
                EmptyView()
            }
            if ["snow-white", "calico", "cream-golden"].contains(coat) {
                Circle().strokeBorder(Color.lineStrong, lineWidth: 1)
            }
        }
        .frame(width: 44, height: 44)
        .clipShape(Circle())
    }
}
