import SwiftUI

struct SessionPickerView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        @Bindable var app = app
        ScreenScroll {
            VStack(alignment: .leading, spacing: 20) {
                ScreenHeader(title: "Meditate", subtitle: Greeting.need())

                VStack(spacing: 12) {
                    ForEach(SessionType.allCases, id: \.self) { type in
                        OptionCard(icon: type.icon, tint: type.tint, title: type.title,
                                   subtitle: type.subtitle(app.companion.species),
                                   isSelected: app.settings.lastSessionType == type) {
                            app.settings.lastSessionType = type
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Length").font(.sectionTitle).foregroundStyle(Color.ink)
                    LengthOptions(selection: $app.settings.lastMinutes)
                    Text("Minutes").font(.micro).foregroundStyle(Color.inkMuted)
                }

                Button { app.path.append(.sounds(pickerMode: true)) } label: {
                    HStack(spacing: 12) {
                        IconView(icon: soundIcon, size: 22)
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Sound").font(.micro).foregroundStyle(Color.inkMuted)
                            Text(app.soundName(app.settings.lastSound)).font(.rowTitle)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Text("Change").font(.chip).foregroundStyle(Color.clay)
                    }
                    .foregroundStyle(Color.ink)
                    .padding(.vertical, 14)
                    .padding(.horizontal, 16)
                    .background(Color.sand, in: RoundedRectangle(cornerRadius: Radius.row, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: Radius.row, style: .continuous))
                }
                .buttonStyle(.pressable)
                .accessibilityLabel("Sound, \(app.soundName(app.settings.lastSound))")
                .accessibilityHint("Change the sound")

                Spacer(minLength: 0)

                PrimaryButton(title: "Start · \(app.settings.lastMinutes) min") {
                    app.activeSession = SessionConfig(type: app.settings.lastSessionType,
                                                      minutes: app.settings.lastMinutes,
                                                      sound: app.settings.lastSound)
                }
            }
            .screenPadding()
        }
        .sensoryFeedback(.selection, trigger: app.settings.lastSessionType) { _, _ in app.settings.haptics }
        .sensoryFeedback(.selection, trigger: app.settings.lastMinutes) { _, _ in app.settings.haptics }
    }

    private var soundIcon: Icon {
        if case .preset(let layer) = app.settings.lastSound { return layer.icon }
        return .sounds
    }
}
