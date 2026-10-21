import SwiftUI

struct SettingsView: View {
    @Environment(AppState.self) private var app
    @State private var editingTime = false
    @State private var pickingTimer = false
    @State private var renaming = false
    @State private var newName = ""
    var onRemindersChange: (Bool) -> Void = { _ in }
    var onLetterAlertsChange: (Bool) -> Void = { _ in }

    var body: some View {
        @Bindable var app = app
        ScreenScroll {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeader(title: "Settings")

                GroupedCard {
                    ToggleRow(title: "Gentle reminders",
                              subtitle: "Every evening at \(app.settings.reminderTimeText)",
                              isOn: Binding(get: { app.settings.reminderOn },
                                            set: { app.settings.reminderOn = $0; onRemindersChange($0) }),
                              standalone: false)
                        .contentShape(Rectangle())
                        .simultaneousGesture(TapGesture().onEnded { editingTime = true })
                        .accessibilityHint("Double tap the row to change the time")
                    CardDivider()
                    ToggleRow(title: "New letter alerts", subtitle: "Tell me when something's in the mailbox",
                              isOn: Binding(get: { app.settings.letterAlerts },
                                            set: { app.settings.letterAlerts = $0; onLetterAlertsChange($0) }),
                              standalone: false)
                }

                GroupedCard {
                    ToggleRow(title: "Spatial audio", subtitle: "Best with headphones",
                              isOn: $app.settings.spatialAudio, standalone: false)
                    CardDivider()
                    ValueRow(title: "Sleep timer", value: app.settings.sleepTimerText) { pickingTimer = true }
                }

                VStack(alignment: .leading, spacing: 12) {
                    RowLabel(title: "Season", subtitle: "Auto follows the calendar")
                    FlowLayout(spacing: 8) {
                        Chip(title: "Auto", isSelected: app.settings.seasonOverride == nil) {
                            app.settings.seasonOverride = nil
                        }
                        ForEach(Season.allCases) { season in
                            Chip(title: season.title, isSelected: app.settings.seasonOverride == season) {
                                app.settings.seasonOverride = season
                            }
                        }
                    }
                }
                .padding(.vertical, 14)
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.card, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                .cardBorder(Radius.card)

                GroupedCard {
                    Button { app.path.append(.companion) } label: {
                        HStack(spacing: 12) {
                            CompanionView(appearance: app.companion, pose: .sleeping)
                                .frame(width: 52, height: 36)
                                .accessibilityHidden(true)
                            Text("Companion").font(.rowTitle).foregroundStyle(Color.ink)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text(app.companion.name).font(FontFamily.nunito(15, .bold, relativeTo: .subheadline))
                                .foregroundStyle(Color.inkMuted)
                            Chevron()
                        }
                        .padding(.vertical, 10)
                        .padding(.horizontal, 16)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                    CardDivider()
                    ValueRow(title: Copy.companionNameRow(app.companion.name), value: app.companion.name) {
                        newName = app.companion.name
                        renaming = true
                    }
                }

                GroupedCard {
                    ToggleRow(title: "Haptics", subtitle: "Little taps when you choose things",
                              isOn: $app.settings.haptics, standalone: false)
                    CardDivider()
                    ValueRow(title: "Pair with your partner", value: pairingText) { app.path.append(.pairing) }
                    CardDivider()
                    ValueRow(title: "About", value: "") { app.path.append(.about) }
                }
            }
            .screenPadding()
        }
        .sheet(isPresented: $editingTime) { reminderTimeSheet }
        .confirmationDialog("Sleep timer", isPresented: $pickingTimer, titleVisibility: .visible) {
            ForEach(UserSettings.sleepTimerOptions, id: \.self) { minutes in
                Button(minutes == 0 ? "Off" : "\(minutes) min") { app.settings.sleepTimerMinutes = minutes }
            }
        }
        .alert(Copy.companionNameRow(app.companion.name), isPresented: $renaming) {
            TextField(Copy.namePlaceholder(app.companion.species), text: $newName)
            Button("Save") {
                let trimmed = newName.trimmingCharacters(in: .whitespaces)
                if !trimmed.isEmpty { app.companion.name = trimmed }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var pairingText: String {
        switch app.settings.role {
        case .unpaired: "Not yet"
        case .listener: "Paired"
        case .writer: "Writing"
        }
    }

    private var reminderTimeSheet: some View {
        @Bindable var app = app
        let binding = Binding<Date>(
            get: {
                Calendar.current.date(from: DateComponents(hour: app.settings.reminderHour,
                                                           minute: app.settings.reminderMinute)) ?? .now
            },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                app.settings.reminderHour = c.hour ?? 21
                app.settings.reminderMinute = c.minute ?? 30
            })
        return NavigationStack {
            DatePicker("Reminder time", selection: binding, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .padding()
                .navigationTitle("Gentle reminder")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { editingTime = false } } }
        }
        .presentationDetents([.height(320)])
        .tint(.clay)
    }
}

struct AboutView: View {
    var body: some View {
        ScreenScroll {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeader(title: "About")
                Text("Garden is a small, cosy place to breathe, made by hand for one person.")
                    .font(.body16).lineHeight(1.45, fontSize: 16).foregroundStyle(Color.ink)
                Text("Fonts: Fredoka, Nunito and Caveat, under the SIL Open Font License. No analytics, no third-party services: your garden and letters stay on your phone and in your private iCloud.")
                    .font(.caption14).foregroundStyle(Color.inkMuted)
                Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")")
                    .font(.micro).foregroundStyle(Color.inkMuted)
            }
            .screenPadding()
        }
    }
}
