import SwiftUI

struct PomodoroSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(PomodoroStore.self) private var store

    var body: some View {
        @Bindable var bindableStore = store

        NavigationStack {
            Form {
                Section(L10n.tr("settings.sec.duration")) {
                    Stepper(L10n.tr("settings.focus_min", store.focusMinutes), value: $bindableStore.focusMinutes, in: 1...90)
                    Stepper(L10n.tr("settings.short_min", store.shortBreakMinutes), value: $bindableStore.shortBreakMinutes, in: 1...30)
                    Stepper(L10n.tr("settings.long_min", store.longBreakMinutes), value: $bindableStore.longBreakMinutes, in: 5...60, step: 5)
                }

                Section(L10n.tr("settings.sec.goal")) {
                    Stepper(L10n.tr("settings.daily_goal", store.dailyGoalPomodoros), value: $bindableStore.dailyGoalPomodoros, in: 1...16)
                    Stepper(L10n.tr("settings.long_interval", store.longBreakInterval), value: $bindableStore.longBreakInterval, in: 2...8)
                    Toggle(L10n.tr("settings.auto_break"), isOn: $bindableStore.autoStartBreak)
                        .tint(BatongTheme.blanketRed)
                    Toggle(L10n.tr("settings.auto_focus"), isOn: $bindableStore.autoStartFocus)
                        .tint(BatongTheme.blanketRed)
                }

                Section(L10n.tr("settings.sec.feedback")) {
                    Toggle(L10n.tr("settings.sound"), isOn: $bindableStore.soundEnabled)
                        .tint(BatongTheme.eyeBlue)

                    if store.soundEnabled {
                        ForEach(AlarmSoundOption.allCases) { option in
                            Button {
                                store.alarmSound = option
                                AlarmSoundPlayer.shared.play(option)
                                BatongFeedback.lightTap(enabled: store.hapticsEnabled)
                            } label: {
                                HStack {
                                    Image(systemName: store.alarmSound == option ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(store.alarmSound == option ? BatongTheme.blanketRed : BatongTheme.inkMuted)
                                    Text(option.title)
                                        .font(BatongTheme.font(size: 14.5))
                                        .foregroundStyle(BatongTheme.inkPrimary)
                                    Spacer()
                                    Image(systemName: "speaker.wave.2.fill")
                                        .font(.system(size: 13))
                                        .foregroundStyle(BatongTheme.eyeBlue)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Toggle(L10n.tr("settings.haptics"), isOn: $bindableStore.hapticsEnabled)
                        .tint(BatongTheme.eyeBlue)
                }

                Section {
                    Button(L10n.tr("settings.restore_default")) {
                        store.focusMinutes = 25
                        store.shortBreakMinutes = 5
                        store.longBreakMinutes = 15
                        store.dailyGoalPomodoros = 8
                        store.longBreakInterval = 4
                    }
                    .foregroundStyle(BatongTheme.eyeBlue)
                }
            }
            .scrollContentBackground(.hidden)
            .background(BatongTheme.creamBackground)
            .navigationTitle(L10n.tr("settings.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.tr("common.done")) {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(BatongTheme.eyeBlue)
                }
            }
        }
    }
}
