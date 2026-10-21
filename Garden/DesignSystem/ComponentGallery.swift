import SwiftUI

/// Every design-system component in its states, for previews and screenshots.
struct ComponentGallery: View {
    @State private var text = ""
    @State private var toggle = true
    @State private var segment = 0
    @State private var length = 10
    @State private var chip = "Auto"
    @State private var mood = "Calm"
    @State private var volume = 70.0
    @State private var seal = SealColor.clay
    @State private var arrival = 1

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    ScreenHeader(title: "Components", subtitle: "Garden design system") { SeedsBadge(count: 12) }
                }
                PrimaryButton(title: "Meditate", icon: .lotus, tint: Season.winter.palette.accent) {}
                PrimaryButton(title: "Save mix") {}.disabled(true)
                SecondaryButton(title: "Back to the garden") {}
                HStack(spacing: 12) {
                    GardenActionButton(icon: .sounds, title: "Sounds") {}
                    GardenActionButton(icon: .decorate, title: "Decorate") {}
                }
                ListRow(icon: .mail, iconBg: Season.autumn.palette.sky, circular: true,
                        title: "A new letter is waiting", subtitle: "Check the mailbox")
                ToggleRow(title: "Gentle reminders", subtitle: "A nudge to breathe, and a ping when a letter arrives",
                          isOn: $toggle)
                GroupedCard {
                    ToggleRow(title: "Spatial audio", subtitle: "Best with headphones", isOn: $toggle, standalone: false)
                    CardDivider()
                    ValueRow(title: "Sleep timer", value: "30 min") {}
                }
                Field(label: "Cat's name") { TextFieldBox(placeholder: "Biscuit", text: $text) }
                Field(label: "Your letter") { TextAreaBox(placeholder: "Hey you, I hope today was gentle…", text: $text) }
                HStack(spacing: 8) {
                    ForEach(["Auto", "Autumn", "Winter"], id: \.self) { title in
                        Chip(title: title, isSelected: chip == title) { chip = title }
                    }
                    Chip(title: "All", isSelected: true, style: .ink) {}
                }
                HStack(spacing: 8) {
                    ForEach(["Sleepy", "Calm", "Lighter"], id: \.self) { title in
                        MoodChip(title: title, isSelected: mood == title) { mood = title }
                    }
                }
                SegmentedPill(options: [(0, "Presets"), (1, "My mixes")], selection: $segment)
                OptionCard(icon: .lotus, tint: .peach, title: "Calm", subtitle: "Settle a busy mind", isSelected: true) {}
                OptionCard(icon: .sleep, tint: .lavender, title: "Sleep", subtitle: "Drift off with the cat",
                           isSelected: false) {}
                LengthOptions(selection: $length)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible())], spacing: 8) {
                    ForEach(Array(["Right now", "After her next session"].enumerated()), id: \.offset) { i, title in
                        SelectTile(title: title, isSelected: arrival == i, kind: .arrival) { arrival = i }
                    }
                }
                DashedAddButton(title: "Make a new mix") {}
                DashedAddButton(title: "Add a photo", icon: .photo, compact: true) {}
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                    SoundTile(icon: .rain, title: "Rain on the window", fill: .rainTile, isPlaying: false) {}
                    SoundTile(icon: .fire, title: "Crackling fire", fill: .peach, isPlaying: true) {}
                    SoundTile(icon: .crickets, title: "Night crickets", fill: .ink, dark: true, isPlaying: false) {}
                }
                MixerRow(icon: .rain, tint: .rainTile, title: "Rain", volume: $volume)
                MixerRow(icon: .purr, tint: .leavesTile, title: "Cat purring", volume: $volume)
                HStack(spacing: 10) {
                    ForEach(SealColor.allCases) { color in
                        SealSwatch(color: color.color, isSelected: seal == color, label: "\(color.label) seal") {
                            seal = color
                        }
                    }
                    Spacer()
                    Badge(text: "1 new")
                }
                SuccessPill(text: "+3 seeds for your garden")
                HStack(spacing: 8) {
                    CircleIconButton(icon: .close, label: "End session", fill: .nightRaised, tint: .cream) {}
                    CircleIconButton(icon: .gear, label: "Settings", size: 32, iconSize: 20, fill: .clear) {}
                }
            }
            .screenPadding()
        }
        .background(Color.cream)
    }
}

#Preview("Components") {
    ComponentGallery()
}
