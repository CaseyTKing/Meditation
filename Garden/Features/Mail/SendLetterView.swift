#if LETTERS // Letters are archived for now: see README, "Bringing letters back".
import SwiftUI
import PhotosUI

struct SendLetterView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var bodyText = ""
    @State private var rule: DeliveryRule = .afterNextSession
    @State private var date = Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now
    @State private var seal: SealColor = .clay
    @State private var photoItem: PhotosPickerItem?
    @State private var photo: Data?
    @State private var showDatePicker = false
    @State private var sending = false
    @State private var error: String?
    var onSend: (Letter) async throws -> Void = { _ in }

    private let columns = [GridItem(.flexible(), spacing: 8), GridItem(.flexible())]

    var body: some View {
        ScreenScroll {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeader(title: "Write a letter", subtitle: "Only you can see this screen") {
                    Button { app.path.append(.sentLetters) } label: {
                        Text("Sent").font(.chip).foregroundStyle(Color.clay)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Sent letters")
                }

                if let error {
                    Text(error).font(.caption14).foregroundStyle(Color.clay)
                        .padding(.vertical, 10).padding(.horizontal, 14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.peach, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                Field(label: "Envelope title") {
                    TextFieldBox(placeholder: "Open when you can't sleep", text: $title, compact: true)
                }
                Field(label: "Your letter") {
                    TextAreaBox(placeholder: "Hey you, I hope today was gentle…", text: $bodyText)
                }

                photoSection

                VStack(alignment: .leading, spacing: 8) {
                    Text("When should it arrive?").font(.sectionTitleSmall).foregroundStyle(Color.ink)
                    EqualColumns(columns: 2, spacing: 8) {
                        ForEach(DeliveryRule.allCases, id: \.self) { r in
                            SelectTile(title: r == .date && rule == .date ? dateTitle : r.title,
                                       isSelected: rule == r, kind: .arrival) {
                                rule = r
                                if r == .date { showDatePicker = true }
                            }
                        }
                    }
                }

                HStack(spacing: 12) {
                    Text("Wax seal").font(.sectionTitleSmall).foregroundStyle(Color.ink)
                    Spacer()
                    HStack(spacing: 2) {
                        ForEach(SealColor.allCases) { color in
                            SealSwatch(color: color.color, isSelected: seal == color, label: "\(color.label) seal") {
                                seal = color
                            }
                        }
                    }
                    .padding(.trailing, -4)
                }

                Spacer(minLength: 0)

                PrimaryButton(title: sending ? "Sealing…" : "Seal and send") { send() }
                    .disabled(!canSend || sending)
            }
            .screenPadding()
        }
        .onChange(of: photoItem) { _, item in
            Task { photo = try? await item?.loadTransferable(type: Data.self) }
        }
        .sheet(isPresented: $showDatePicker) {
            NavigationStack {
                DatePicker("Arrives", selection: $date, in: Date.now..., displayedComponents: [.date, .hourAndMinute])
                    .datePickerStyle(.graphical)
                    .tint(.clay)
                    .padding()
                    .navigationTitle("Pick a date")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showDatePicker = false } } }
            }
            .presentationDetents([.medium, .large])
        }
    }

    private var canSend: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty && !bodyText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private var dateTitle: String { date.formatted(.dateTime.day().month(.abbreviated).hour().minute()) }

    @ViewBuilder private var photoSection: some View {
        if let photo, let image = UIImage(data: photo) {
            ZStack(alignment: .topTrailing) {
                Image(uiImage: image)
                    .resizable().scaledToFill()
                    .frame(height: 120).frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .accessibilityLabel("Attached photo")
                CircleIconButton(icon: .close, label: "Remove photo", size: 32, iconSize: 16, fill: .cream) {
                    self.photo = nil
                    photoItem = nil
                }
                .padding(8)
            }
        } else {
            PhotosPicker(selection: $photoItem, matching: .images) {
                HStack(spacing: 8) {
                    IconView(icon: .photo, size: 20)
                    Text("Add a photo").font(.label)
                }
                .foregroundStyle(Color.clay)
                .frame(maxWidth: .infinity, minHeight: 56)
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.lineStrong, style: StrokeStyle(lineWidth: 2, dash: [6, 5])))
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
        }
    }

    private func send() {
        let letter = Letter(title: title.trimmingCharacters(in: .whitespaces), body: bodyText, photo: photo,
                            seal: seal, rule: rule, deliverAt: rule == .date ? date : nil)
        sending = true
        error = nil
        Task {
            defer { sending = false }
            do {
                try await onSend(letter)
                app.show("Sealed and on its way")
                dismiss()
            } catch {
                self.error = error.localizedDescription
            }
        }
    }
}

struct SentLettersView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        ScreenScroll {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeader(title: "Sent letters")
                if app.sentLetters.isEmpty {
                    Text("Nothing sent yet. Your first letter is waiting to be written.")
                        .font(.body16).foregroundStyle(Color.inkMuted)
                }
                ForEach(app.sentLetters.sorted { $0.createdAt > $1.createdAt }) { letter in
                    ListRow(title: letter.title, subtitle: status(letter)) {
                        Circle().fill(letter.seal.color).frame(width: 40, height: 40)
                    } trailing: {
                        if letter.heartedAt != nil {
                            IconView(icon: .heart, size: 20).foregroundStyle(Color(hex: "#C2574A"))
                                .accessibilityLabel("She sent a heart")
                        }
                    }
                }
            }
            .screenPadding()
        }
    }

    private func status(_ letter: Letter) -> String {
        if let read = letter.readAt { return "Read \(RelativeDay.string(for: read).lowercased())" }
        if let delivered = letter.deliveredAt { return "Delivered \(RelativeDay.string(for: delivered).lowercased())" }
        switch letter.rule {
        case .afterNextSession: return "Waiting for her next session"
        case .bedtime: return "Arrives at bedtime"
        case .date: return "Arrives \(letter.deliverAt?.formatted(.dateTime.day().month().hour().minute()) ?? "soon")"
        case .now: return "On its way"
        }
    }
}
#endif
