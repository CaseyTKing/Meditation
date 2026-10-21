import SwiftUI

struct SoundsView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    /// From the Session picker: tapping selects and goes back.
    var pickerMode = false
    @State private var tab = 0
    @State private var playing: SoundChoice?

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible())]

    var body: some View {
        ScreenScroll {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeader(title: "Sounds")
                SegmentedPill(options: [(0, "Presets"), (1, "My mixes")], selection: $tab)

                if tab == 0 {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(SoundLayer.presets) { layer in
                            SoundTile(icon: layer.icon, title: layer.presetTitle, fill: layer.tile,
                                      dark: layer == .crickets, isPlaying: isActive(.preset(layer))) {
                                tap(.preset(layer))
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Your mixes").font(.sectionTitle).foregroundStyle(Color.ink)
                    ForEach(app.mixes) { mix in
                        mixRow(mix)
                    }
                    DashedAddButton(title: "Make a new mix") { app.path.append(.mixer(nil)) }
                }
            }
            .screenPadding()
        }
        .onDisappear {
            // Browsing sounds is a preview; it stops when you leave.
            if playing != nil && app.activeSession == nil { AudioEngine.shared.stop(fade: 1) }
        }
    }

    private func mixRow(_ mix: SoundMix) -> some View {
        let active = isActive(.mix(mix.id))
        return Button { tap(.mix(mix.id)) } label: {
            ListRow(title: mix.name, subtitle: mix.subtitle) {
                IconTile(icon: active && !pickerMode ? .pause : .play, fill: active ? .peach : .sand, iconSize: 20)
            } trailing: {
                EmptyView()
            }
            .cardBorder(Radius.row, color: active ? .clay : .clear, width: 2)
        }
        .buttonStyle(.pressable)
        .contextMenu {
            Button("Edit mix", systemImage: "slider.horizontal.3") { app.path.append(.mixer(mix.id)) }
            Button("Delete", systemImage: "trash", role: .destructive) {
                app.mixes.removeAll { $0.id == mix.id }
            }
        }
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    private func isActive(_ choice: SoundChoice) -> Bool {
        pickerMode ? app.settings.lastSound == choice : playing == choice
    }

    private func tap(_ choice: SoundChoice) {
        if pickerMode {
            app.settings.lastSound = choice
            dismiss()
        } else {
            // Only one sound plays at a time; tapping the playing one stops it.
            if playing == choice {
                playing = nil
                AudioEngine.shared.stop(fade: 1.5)
            } else {
                playing = choice
                AudioEngine.shared.spatialEnabled = app.settings.spatialAudio
                Task { await AudioEngine.shared.play(choice.layers(mixes: app.mixes), crossfade: 2) }
            }
        }
    }
}
