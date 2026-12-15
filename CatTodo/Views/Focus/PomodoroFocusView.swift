import SwiftUI
import SwiftData

struct PomodoroFocusView: View {
    @Environment(PomodoroStore.self) private var store
    @Query(sort: \TodoItem.sortOrder) private var allTasks: [TodoItem]
    @Query(sort: \PomodoroRecord.endTime, order: .reverse) private var allRecords: [PomodoroRecord]

    @State private var showSettingsSheet = false
    @State private var showTaskPickerSheet = false
    @State private var pendingAction: PendingTimerAction?

    private enum PendingTimerAction: Identifiable {
        case reset
        case skip
        case switchPhase(PomodoroPhase)

        var id: String {
            switch self {
            case .reset: return "reset"
            case .skip: return "skip"
            case .switchPhase(let p): return "phase_\(p.rawValue)"
            }
        }

        var message: String {
            switch self {
            case .reset:
                return L10n.tr("focus.confirm.reset_msg")
            case .skip:
                return L10n.tr("focus.confirm.skip_msg")
            case .switchPhase(let p):
                return L10n.tr("focus.confirm.switch_msg", p.title)
            }
        }

        var confirmTitle: String {
            switch self {
            case .reset: return L10n.tr("focus.confirm.reset_btn")
            case .skip: return L10n.tr("focus.confirm.skip_btn")
            case .switchPhase: return L10n.tr("focus.confirm.switch_btn")
            }
        }
    }

    private var activeTask: TodoItem? {
        store.resolveActiveTask(from: allTasks)
    }

    private var todayRecords: [PomodoroRecord] {
        let cal = Calendar.current
        return allRecords.filter { cal.isDateInToday($0.endTime) }
    }

    private var todayPomodoroCount: Int {
        todayRecords.count
    }

    private var todayFocusMinutes: Int {
        todayRecords.reduce(0) { $0 + $1.durationMinutes }
    }

    private var ringAccentColor: Color {
        store.phase == .focus ? BatongTheme.blanketRed : BatongTheme.sageGreen
    }

    /// Remaining proportion so ring starts full and sweeps down clockwise like the mockup
    private var remainingProportion: CGFloat {
        let total = CGFloat(max(1, store.totalSecondsForCurrentPhase))
        return CGFloat(store.remainingSeconds) / total
    }

    var body: some View {
        VStack(spacing: 0) {
            topNavigationBar

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    currentTaskCard
                    phaseSegmentPicker

                    Spacer(minLength: 10)

                    catTimerDial
                        .padding(.top, 6)

                    VStack(spacing: 6) {
                        Text(store.formattedTime)
                            .font(BatongTheme.numericFont(size: 50, weight: .bold))
                            .foregroundStyle(BatongTheme.inkPrimary)
                            .contentTransition(.numericText(countsDown: true))

                        Text(store.companionSubtitle)
                            .font(BatongTheme.font(size: 13.5))
                            .foregroundStyle(BatongTheme.inkSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                    }

                    playbackControlButtons
                        .padding(.top, 10)

                    Spacer(minLength: 18)

                    dailyProgressFooter
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 20)
            }
        }
        .background(BatongTheme.creamBackground.ignoresSafeArea())
        .sheet(isPresented: $showSettingsSheet) {
            PomodoroSettingsSheet()
        }
        .sheet(isPresented: $showTaskPickerSheet) {
            ActiveTaskPickerSheet()
        }
        .confirmationDialog(
            pendingAction?.message ?? "",
            isPresented: Binding(
                get: { pendingAction != nil },
                set: { if !$0 { pendingAction = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let action = pendingAction {
                Button(action.confirmTitle, role: .destructive) {
                    execute(action)
                    pendingAction = nil
                }
                Button(L10n.tr("focus.confirm.keep"), role: .cancel) {
                    pendingAction = nil
                }
            }
        }
    }

    private var topNavigationBar: some View {
        HStack {
            Button {
                BatongFeedback.lightTap(enabled: store.hapticsEnabled)
                store.selectedTab = .today
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .semibold))
                    Text(L10n.tr("myday.title"))
                        .font(BatongTheme.font(size: 15, weight: .medium))
                }
                .foregroundStyle(BatongTheme.eyeBlue)
            }

            Spacer()

            Text(L10n.tr("focus.title"))
                .font(BatongTheme.font(size: 17, weight: .semibold))
                .foregroundStyle(BatongTheme.inkPrimary)

            Spacer()

            Button {
                BatongFeedback.lightTap(enabled: store.hapticsEnabled)
                showSettingsSheet = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(BatongTheme.inkPrimary)
                    .frame(width: 72, alignment: .trailing)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .padding(.bottom, 12)
    }

    private var currentTaskCard: some View {
        Button {
            showTaskPickerSheet = true
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.tr("focus.current_task"))
                        .font(BatongTheme.font(size: 11.5))
                        .foregroundStyle(BatongTheme.inkSecondary)

                    Text(activeTask?.title ?? L10n.tr("focus.free_focus_pick"))
                        .font(BatongTheme.font(size: 16, weight: .bold))
                        .foregroundStyle(BatongTheme.inkPrimary)
                        .lineLimit(1)
                }

                Spacer()

                if let task = activeTask {
                    HStack(spacing: 5) {
                        TomatoBadgeIcon(size: 13)
                        Text("\(task.completedPomodoros)/\(task.estimatedPomodoros)")
                            .font(BatongTheme.numericFont(size: 13.5, weight: .semibold))
                            .foregroundStyle(BatongTheme.inkSecondary)
                    }
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(BatongTheme.inkMuted)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(BatongTheme.cardWhite)
                    .shadow(color: .black.opacity(0.025), radius: 5, y: 2)
            )
        }
        .buttonStyle(.plain)
    }

    private var catVisualState: BatongVisualState {
        switch store.phase {
        case .focus:
            return store.isRunning ? .welding : .supervising
        case .shortBreak:
            return .shortBreak
        case .longBreak:
            return .longBreak
        }
    }

    private func phaseIcon(for phase: PomodoroPhase) -> String {
        switch phase {
        case .focus: return "flame.fill"
        case .shortBreak: return "bed.double.fill"
        case .longBreak: return "moon.zzz.fill"
        }
    }

    private var phaseSegmentPicker: some View {
        HStack(spacing: 4) {
            ForEach(PomodoroPhase.allCases) { phase in
                let isSelected = store.phase == phase
                Button {
                    guard store.phase != phase else { return }
                    if store.shouldConfirmInterrupt {
                        pendingAction = .switchPhase(phase)
                    } else {
                        store.selectPhase(phase)
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: phaseIcon(for: phase))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(isSelected ? (phase == .focus ? BatongTheme.blanketRed : BatongTheme.sageGreen) : BatongTheme.inkSecondary)
                        Text("\(phase.title) \(store.minutes(for: phase))")
                            .font(BatongTheme.font(size: 13, weight: isSelected ? .semibold : .regular))
                            .foregroundStyle(isSelected ? BatongTheme.inkPrimary : BatongTheme.inkSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(isSelected ? BatongTheme.cardWhite : Color.clear)
                            .shadow(color: isSelected ? .black.opacity(0.05) : .clear, radius: 3, y: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(BatongTheme.warmSlot)
        )
    }

    private var catTimerDial: some View {
        ZStack {
            Circle()
                .stroke(BatongTheme.warmSlot, lineWidth: 10)
                .frame(width: 220, height: 220)

            Circle()
                .trim(from: 0, to: remainingProportion)
                .stroke(
                    ringAccentColor,
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: 220, height: 220)
                .animation(.linear(duration: 0.35), value: remainingProportion)

            BatongAnimatedAvatar(state: catVisualState, size: 184)
                .animation(.easeInOut(duration: 0.3), value: store.phase)
                .animation(.easeInOut(duration: 0.3), value: store.isRunning)
        }
    }

    private var playbackControlButtons: some View {
        HStack(spacing: 28) {
            // Reset
            Button {
                if store.shouldConfirmInterrupt {
                    pendingAction = .reset
                } else {
                    store.resetCurrentPhase()
                }
            } label: {
                Circle()
                    .fill(BatongTheme.cardWhite)
                    .frame(width: 48, height: 48)
                    .shadow(color: .black.opacity(0.04), radius: 5, y: 2)
                    .overlay(
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(BatongTheme.inkPrimary)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("重置计时")

            // Start / Pause
            Button {
                store.toggleStartPause()
            } label: {
                Circle()
                    .fill(ringAccentColor)
                    .frame(width: 72, height: 72)
                    .shadow(color: ringAccentColor.opacity(0.32), radius: 10, y: 5)
                    .overlay(
                        Image(systemName: store.isRunning ? "pause.fill" : "play.fill")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.white)
                            .offset(x: store.isRunning ? 0 : 2)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(store.isRunning ? "暂停专注" : "开始专注")

            // Skip
            Button {
                if store.shouldConfirmInterrupt {
                    pendingAction = .skip
                } else {
                    store.skipToNextPhase()
                }
            } label: {
                Circle()
                    .fill(BatongTheme.cardWhite)
                    .frame(width: 48, height: 48)
                    .shadow(color: .black.opacity(0.04), radius: 5, y: 2)
                    .overlay(
                        Image(systemName: "forward.end")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(BatongTheme.inkPrimary)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("跳过当前阶段")
        }
    }

    private var dailyProgressFooter: some View {
        let dotTotal = min(12, max(store.dailyGoalPomodoros, todayPomodoroCount))
        return HStack {
            HStack(spacing: 5) {
                ForEach(0..<dotTotal, id: \.self) { index in
                    if index < todayPomodoroCount {
                        Circle()
                            .fill(BatongTheme.blanketRed)
                            .frame(width: 10, height: 10)
                    } else {
                        Circle()
                            .stroke(BatongTheme.blanketRed.opacity(0.42), lineWidth: 1.4)
                            .frame(width: 10, height: 10)
                    }
                }
            }

            Spacer()

            Text(L10n.tr("focus.summary", todayPomodoroCount, todayFocusMinutes))
                .font(BatongTheme.font(size: 12.5, weight: .medium))
                .foregroundStyle(BatongTheme.inkSecondary)
        }
        .padding(.horizontal, 4)
        .padding(.top, 8)
    }

    private func execute(_ action: PendingTimerAction) {
        switch action {
        case .reset:
            store.resetCurrentPhase()
        case .skip:
            store.skipToNextPhase()
        case .switchPhase(let phase):
            store.selectPhase(phase)
        }
    }
}

// MARK: - Active Task Picker Sheet
private struct ActiveTaskPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(PomodoroStore.self) private var store
    @Query(sort: \TodoItem.sortOrder) private var allTasks: [TodoItem]

    private var incompleteTasks: [TodoItem] {
        allTasks.filter { !$0.isCompleted }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        store.activeTaskID = nil
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: "sparkles")
                                .foregroundStyle(BatongTheme.blanketRed)
                            Text(L10n.tr("focus.picker.free"))
                                .font(BatongTheme.font(size: 15, weight: .medium))
                                .foregroundStyle(BatongTheme.inkPrimary)
                            Spacer()
                            if store.activeTaskID == nil {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(BatongTheme.blanketRed)
                            }
                        }
                    }
                }

                Section(L10n.tr("focus.picker.section")) {
                    ForEach(incompleteTasks) { task in
                        Button {
                            store.activeTaskID = task.id
                            dismiss()
                        } label: {
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(task.listColor)
                                    .frame(width: 9, height: 9)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(task.title)
                                        .font(BatongTheme.font(size: 15, weight: .medium))
                                        .foregroundStyle(BatongTheme.inkPrimary)
                                    Text("\(task.listName) · 🍅 \(task.completedPomodoros)/\(task.estimatedPomodoros)")
                                        .font(BatongTheme.font(size: 12))
                                        .foregroundStyle(BatongTheme.inkSecondary)
                                }

                                Spacer()

                                if store.activeTaskID == task.id {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(BatongTheme.blanketRed)
                                }
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(BatongTheme.creamBackground)
            .navigationTitle(L10n.tr("focus.picker.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.close")) { dismiss() }
                        .foregroundStyle(BatongTheme.inkSecondary)
                }
            }
        }
    }
}
