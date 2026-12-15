import SwiftUI
import SwiftData

struct VoiceAddTaskSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(PomodoroStore.self) private var store

    @Query(sort: \TaskList.sortOrder) private var lists: [TaskList]
    @Query(sort: \TodoItem.sortOrder) private var allTasks: [TodoItem]

    @State private var speech = SpeechRecognizerService()
    @State private var selectedListID: UUID?
    @State private var estimatedPomodoros: Int = 1
    @State private var isImportant: Bool = false
    @State private var pulse = false

    private var trimmedTranscript: String {
        speech.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    microphoneSection
                    transcriptCard
                    quickOptionsCard
                    saveButton
                }
                .padding(18)
            }
            .background(BatongTheme.creamBackground.ignoresSafeArea())
            .navigationTitle(L10n.tr("voice.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.cancel")) {
                        speech.stopRecording()
                        dismiss()
                    }
                    .foregroundStyle(BatongTheme.inkSecondary)
                }
            }
            .onAppear {
                if selectedListID == nil {
                    selectedListID = lists.first?.id
                }
                Task {
                    await speech.startRecording(locale: store.appLanguage.locale)
                }
            }
            .onDisappear {
                speech.stopRecording()
            }
        }
    }

    private var microphoneSection: some View {
        VStack(spacing: 12) {
            ZStack {
                if speech.isRecording {
                    Circle()
                        .fill(BatongTheme.blanketRed.opacity(0.16))
                        .frame(width: 112, height: 112)
                        .scaleEffect(pulse ? 1.22 : 0.94)
                        .animation(.easeInOut(duration: 0.75).repeatForever(autoreverses: true), value: pulse)
                }

                Button {
                    BatongFeedback.mediumTap(enabled: store.hapticsEnabled)
                    speech.toggleRecording(locale: store.appLanguage.locale)
                } label: {
                    Circle()
                        .fill(speech.isRecording ? BatongTheme.blanketRed : BatongTheme.eyeBlue)
                        .frame(width: 82, height: 82)
                        .shadow(color: (speech.isRecording ? BatongTheme.blanketRed : BatongTheme.eyeBlue).opacity(0.32), radius: 10, y: 5)
                        .overlay(
                            Image(systemName: speech.isRecording ? "stop.fill" : "mic.fill")
                                .font(.system(size: 28, weight: .bold))
                                .foregroundStyle(.white)
                        )
                }
                .buttonStyle(.plain)
            }
            .frame(height: 116)
            .onChange(of: speech.isRecording) { _, recording in
                pulse = recording
            }

            Text(speech.isRecording ? L10n.tr("voice.listening") : L10n.tr("voice.tap_to_speak"))
                .font(BatongTheme.font(size: 14.5, weight: .semibold))
                .foregroundStyle(speech.isRecording ? BatongTheme.blanketRed : BatongTheme.inkPrimary)

            if let err = speech.errorMessage {
                Text(err)
                    .font(BatongTheme.font(size: 12))
                    .foregroundStyle(BatongTheme.blanketRed)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.top, 4)
    }

    private var transcriptCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField(L10n.tr("voice.transcript_placeholder"), text: $speech.transcript, axis: .vertical)
                .font(BatongTheme.font(size: 16, weight: .medium))
                .foregroundStyle(BatongTheme.inkPrimary)
                .lineLimit(3...6)

            if !trimmedTranscript.isEmpty {
                HStack {
                    Spacer()
                    Button {
                        speech.transcript = ""
                    } label: {
                        Text(L10n.tr("voice.clear"))
                            .font(BatongTheme.font(size: 12))
                            .foregroundStyle(BatongTheme.inkSecondary)
                    }
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(BatongTheme.cardWhite)
        )
    }

    private var quickOptionsCard: some View {
        VStack(spacing: 12) {
            HStack {
                Label(L10n.tr("task.detail.list"), systemImage: "folder")
                    .font(BatongTheme.font(size: 14.5))
                    .foregroundStyle(BatongTheme.inkPrimary)
                Spacer()
                Menu {
                    ForEach(lists) { list in
                        Button(list.name) {
                            selectedListID = list.id
                        }
                    }
                } label: {
                    let currentList = lists.first(where: { $0.id == selectedListID }) ?? lists.first
                    HStack(spacing: 6) {
                        Circle()
                            .fill(currentList?.color ?? BatongTheme.eyeBlue)
                            .frame(width: 8, height: 8)
                        Text(currentList?.name ?? L10n.tr("common.uncategorized"))
                            .font(BatongTheme.font(size: 14, weight: .medium))
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 10))
                    }
                    .foregroundStyle(BatongTheme.eyeBlue)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(BatongTheme.creamBackground))
                }
            }

            Divider().overlay(BatongTheme.hairline)

            Stepper(value: $estimatedPomodoros, in: 1...10) {
                HStack(spacing: 6) {
                    TomatoBadgeIcon(size: 13)
                    Text(L10n.tr("voice.est_pomo", estimatedPomodoros))
                        .font(BatongTheme.font(size: 14.5))
                        .foregroundStyle(BatongTheme.inkPrimary)
                }
            }

            Divider().overlay(BatongTheme.hairline)

            Toggle(isOn: $isImportant) {
                Label(L10n.tr("task.detail.important"), systemImage: "star")
                    .font(BatongTheme.font(size: 14.5))
                    .foregroundStyle(BatongTheme.inkPrimary)
            }
            .tint(BatongTheme.blanketRed)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(BatongTheme.cardWhite)
        )
    }

    private var saveButton: some View {
        Button {
            saveVoiceTask()
        } label: {
            Text(L10n.tr("voice.add_today"))
                .font(BatongTheme.font(size: 15.5, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(trimmedTranscript.isEmpty ? BatongTheme.inkMuted : BatongTheme.eyeBlue)
                )
        }
        .disabled(trimmedTranscript.isEmpty)
    }

    private func saveVoiceTask() {
        speech.stopRecording()
        guard !trimmedTranscript.isEmpty else { return }

        let matchedList = lists.first(where: { $0.id == selectedListID }) ?? lists.first
        let nextOrder = (allTasks.map(\.sortOrder).max() ?? 0) + 1
        let item = TodoItem(
            title: trimmedTranscript,
            isInMyDay: true,
            isImportant: isImportant,
            estimatedPomodoros: estimatedPomodoros,
            sortOrder: nextOrder,
            list: matchedList
        )
        modelContext.insert(item)
        try? modelContext.save()
        BatongFeedback.success(hapticsEnabled: store.hapticsEnabled, soundEnabled: false)
        dismiss()
    }
}
