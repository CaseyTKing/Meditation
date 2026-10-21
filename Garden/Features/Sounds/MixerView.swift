import SwiftUI

struct MixerView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    var editing: UUID?

    @State private var name = ""
    @State private var layers: [MixLayer] = []
    @State private var loaded = false
    @State private var showAdd = false
    @State private var previewing = false
    @State private var rowHeight: CGFloat = 80

    var body: some View {
        ScreenScroll {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeader(title: editing == nil ? "New mix" : "Edit mix")

                Field(label: "Name") {
                    TextFieldBox(placeholder: "Rainy reading nook", text: $name)
                }

                VStack(spacing: 10) {
                    // A List gives native swipe-to-delete; rows keep the card look.
                    List {
                        ForEach($layers, id: \.layer) { $item in
                            MixerRow(icon: item.layer.icon, tint: item.layer == .crickets ? .lavender : item.layer.tile,
                                     title: item.layer.layerTitle, volume: $item.volume)
                                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { rowHeight = $0 + 10 }
                                .listRowInsets(EdgeInsets(top: 5, leading: 0, bottom: 5, trailing: 0))
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                        }
                        .onDelete { layers.remove(atOffsets: $0) }
                    }
                    .listStyle(.plain)
                    .scrollDisabled(true)
                    .scrollContentBackground(.hidden)
                    .frame(height: CGFloat(layers.count) * rowHeight)
                    .padding(.vertical, -5)

                    if !available.isEmpty {
                        DashedAddButton(title: "Add a sound") { showAdd = true }
                    }
                }

                Spacer(minLength: 0)

                HStack(spacing: 12) {
                    Button { togglePreview() } label: {
                        IconView(icon: previewing ? .pause : .play, size: 24)
                            .foregroundStyle(Color.ink)
                            .frame(width: 60, height: 60)
                            .background(Color.sand, in: Circle())
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel(previewing ? "Stop preview" : "Preview mix")
                    PrimaryButton(title: "Save mix") { save() }
                        .disabled(!canSave)
                }
            }
            .screenPadding()
        }
        .onAppear(perform: load)
        .onChange(of: layers) { old, new in
            guard previewing else { return }
            // Sliders change the live volume; adding or removing a layer updates the mix.
            if old.map(\.layer) == new.map(\.layer) {
                for item in new { AudioEngine.shared.setVolume(item.volume, for: item.layer) }
            } else {
                Task { await AudioEngine.shared.play(new, crossfade: 1) }
            }
        }
        .onDisappear { if previewing { AudioEngine.shared.stop(fade: 1) } }
        .sheet(isPresented: $showAdd) { addSheet }
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && !layers.isEmpty
    }

    private var available: [SoundLayer] {
        SoundLayer.mixable(for: app.companion.species).filter { l in !layers.contains { $0.layer == l } }
    }

    private var addSheet: some View {
        NavigationStack {
            List(available) { layer in
                Button {
                    layers.append(MixLayer(layer: layer, volume: layer.defaultVolume))
                    showAdd = false
                } label: {
                    HStack(spacing: 12) {
                        IconTile(icon: layer.icon, fill: layer == .crickets ? .lavender : layer.tile, iconSize: 20)
                        Text(layer.layerTitle).font(.rowTitle).foregroundStyle(Color.ink)
                    }
                }
                .listRowBackground(Color.card)
            }
            .scrollContentBackground(.hidden)
            .background(Color.cream)
            .navigationTitle("Add a sound")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showAdd = false } } }
        }
        .presentationDetents([.medium, .large])
        .tint(.clay)
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let editing, let mix = app.mix(editing) {
            name = mix.name
            layers = mix.layers
        } else {
            let pet: SoundLayer = app.companion.species == .cat ? .purr : .snoring
            layers = [.rain, .fire, pet, .wind].map { MixLayer(layer: $0, volume: $0.defaultVolume) }
        }
    }

    private func togglePreview() {
        previewing.toggle()
        if previewing {
            AudioEngine.shared.spatialEnabled = app.settings.spatialAudio
            Task { await AudioEngine.shared.play(layers, crossfade: 1.5) }
        } else {
            AudioEngine.shared.stop(fade: 1)
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        if let editing, let i = app.mixes.firstIndex(where: { $0.id == editing }) {
            app.mixes[i].name = trimmed
            app.mixes[i].layers = layers
        } else {
            app.mixes.append(SoundMix(name: trimmed, layers: layers))
        }
        dismiss()
    }
}
