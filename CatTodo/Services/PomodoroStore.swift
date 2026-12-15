import Foundation
import SwiftUI
import SwiftData
import UserNotifications
import Observation

enum AppTab: Int, CaseIterable {
    case today = 0
    case focus = 1
    case lists = 2
    case batong = 3
}

enum PomodoroPhase: String, CaseIterable, Identifiable {
    case focus
    case shortBreak
    case longBreak

    var id: String { rawValue }

    var title: String {
        switch self {
        case .focus: return L10n.tr("focus.phase.focus")
        case .shortBreak: return L10n.tr("focus.phase.short")
        case .longBreak: return L10n.tr("focus.phase.long")
        }
    }

    var isBreak: Bool {
        self != .focus
    }
}

@Observable
@MainActor
final class PomodoroStore {
    // MARK: - Navigation & Active Task
    var selectedTab: AppTab = .today
    var activeTaskID: UUID?

    // MARK: - Language
    var appLanguage: AppLanguage {
        didSet {
            UserDefaults.standard.set(appLanguage.rawValue, forKey: "batong_appLanguage")
            L10n.updateLanguage(appLanguage)
        }
    }

    // MARK: - Persisted Settings
    var focusMinutes: Int {
        didSet {
            UserDefaults.standard.set(focusMinutes, forKey: "batong_focusMinutes")
            if phase == .focus && !isRunning && !hasInvestedTime {
                remainingSeconds = focusMinutes * 60
            }
        }
    }
    var shortBreakMinutes: Int {
        didSet {
            UserDefaults.standard.set(shortBreakMinutes, forKey: "batong_shortBreakMinutes")
            if phase == .shortBreak && !isRunning && !hasInvestedTime {
                remainingSeconds = shortBreakMinutes * 60
            }
        }
    }
    var longBreakMinutes: Int {
        didSet {
            UserDefaults.standard.set(longBreakMinutes, forKey: "batong_longBreakMinutes")
            if phase == .longBreak && !isRunning && !hasInvestedTime {
                remainingSeconds = longBreakMinutes * 60
            }
        }
    }
    var dailyGoalPomodoros: Int {
        didSet { UserDefaults.standard.set(dailyGoalPomodoros, forKey: "batong_dailyGoal") }
    }
    var longBreakInterval: Int {
        didSet { UserDefaults.standard.set(longBreakInterval, forKey: "batong_longBreakInterval") }
    }
    var autoStartBreak: Bool {
        didSet { UserDefaults.standard.set(autoStartBreak, forKey: "batong_autoStartBreak") }
    }
    var autoStartFocus: Bool {
        didSet { UserDefaults.standard.set(autoStartFocus, forKey: "batong_autoStartFocus") }
    }
    var hapticsEnabled: Bool {
        didSet { UserDefaults.standard.set(hapticsEnabled, forKey: "batong_hapticsEnabled") }
    }
    var soundEnabled: Bool {
        didSet { UserDefaults.standard.set(soundEnabled, forKey: "batong_soundEnabled") }
    }
    var alarmSound: AlarmSoundOption {
        didSet { UserDefaults.standard.set(alarmSound.rawValue, forKey: "batong_alarmSound") }
    }

    // MARK: - Timer State
    var phase: PomodoroPhase = .focus
    var remainingSeconds: Int
    var isRunning: Bool = false
    var completedCyclesInStreak: Int = 0
    var completionBannerMessage: String?
    var activeAlarmTitle: String?
    var activeAlarmSubtitle: String?

    private var targetEndDate: Date?
    private var phaseStartedAt: Date?
    private var ticker: Timer?
    var modelContext: ModelContext?

    private static let notificationID = "com.batong.CatTodo.pomodoroTimerEnd"

    init() {
        let defaults = UserDefaults.standard
        let fMin = defaults.object(forKey: "batong_focusMinutes") as? Int ?? 25
        let sMin = defaults.object(forKey: "batong_shortBreakMinutes") as? Int ?? 5
        let lMin = defaults.object(forKey: "batong_longBreakMinutes") as? Int ?? 15
        let goal = defaults.object(forKey: "batong_dailyGoal") as? Int ?? 8
        let interval = defaults.object(forKey: "batong_longBreakInterval") as? Int ?? 4

        let savedLang = defaults.string(forKey: "batong_appLanguage") ?? AppLanguage.system.rawValue
        let lang = AppLanguage(rawValue: savedLang) ?? .system
        self.appLanguage = lang
        L10n.updateLanguage(lang)

        self.focusMinutes = max(1, fMin)
        self.shortBreakMinutes = max(1, sMin)
        self.longBreakMinutes = max(1, lMin)
        self.dailyGoalPomodoros = max(1, goal)
        self.longBreakInterval = max(2, interval)
        self.autoStartBreak = defaults.bool(forKey: "batong_autoStartBreak")
        self.autoStartFocus = defaults.bool(forKey: "batong_autoStartFocus")
        self.hapticsEnabled = defaults.object(forKey: "batong_hapticsEnabled") as? Bool ?? true
        self.soundEnabled = defaults.object(forKey: "batong_soundEnabled") as? Bool ?? true
        let savedSound = defaults.string(forKey: "batong_alarmSound") ?? AlarmSoundOption.meowChime.rawValue
        self.alarmSound = AlarmSoundOption(rawValue: savedSound) ?? .meowChime
        self.remainingSeconds = max(1, fMin) * 60
    }

    // MARK: - Computed Helpers
    var totalSecondsForCurrentPhase: Int {
        switch phase {
        case .focus: return focusMinutes * 60
        case .shortBreak: return shortBreakMinutes * 60
        case .longBreak: return longBreakMinutes * 60
        }
    }

    func minutes(for phase: PomodoroPhase) -> Int {
        switch phase {
        case .focus: return focusMinutes
        case .shortBreak: return shortBreakMinutes
        case .longBreak: return longBreakMinutes
        }
    }

    var progress: Double {
        let total = Double(max(1, totalSecondsForCurrentPhase))
        let elapsed = total - Double(remainingSeconds)
        return min(max(elapsed / total, 0.0), 1.0)
    }

    /// Ring progress: shows elapsed proportion while running/paused, or full subtle ring before start
    var displayRingTrim: CGFloat {
        if !hasInvestedTime && !isRunning {
            return 0.0
        }
        return CGFloat(1.0 - Double(remainingSeconds) / Double(max(1, totalSecondsForCurrentPhase)))
    }

    var formattedTime: String {
        let mins = remainingSeconds / 60
        let secs = remainingSeconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    var hasInvestedTime: Bool {
        remainingSeconds < totalSecondsForCurrentPhase
    }

    /// Whether Reset / Skip should ask for confirmation to prevent accidental taps
    var shouldConfirmInterrupt: Bool {
        let elapsed = totalSecondsForCurrentPhase - remainingSeconds
        return isRunning || elapsed >= 15
    }

    var companionSubtitle: String {
        switch phase {
        case .focus:
            if isRunning {
                return L10n.tr("focus.sub.running")
            } else if hasInvestedTime {
                return L10n.tr("focus.sub.paused")
            } else {
                return L10n.tr("focus.sub.ready")
            }
        case .shortBreak:
            return isRunning ? L10n.tr("focus.sub.short_running") : L10n.tr("focus.sub.short_ready")
        case .longBreak:
            return isRunning ? L10n.tr("focus.sub.long_running") : L10n.tr("focus.sub.long_ready")
        }
    }

    var bannerStatusText: String {
        if isRunning {
            return phase == .focus
                ? L10n.tr("focus.banner.working", formattedTime)
                : L10n.tr("focus.banner.resting", formattedTime)
        }
        return L10n.tr("focus.banner.supervising")
    }

    // MARK: - Task Binding & Jump
    func startFocus(for task: TodoItem) {
        BatongFeedback.mediumTap(enabled: hapticsEnabled)
        activeTaskID = task.id
        if !isRunning && phase != .focus {
            selectPhase(.focus)
        }
        selectedTab = .focus
    }

    func resolveActiveTask(from tasks: [TodoItem]) -> TodoItem? {
        if let id = activeTaskID, let matched = tasks.first(where: { $0.id == id }) {
            return matched
        }
        return nil
    }

    // MARK: - Timer Controls
    func toggleStartPause() {
        BatongFeedback.mediumTap(enabled: hapticsEnabled)
        if isRunning {
            pause()
        } else {
            start()
        }
    }

    func start() {
        guard !isRunning else { return }
        if remainingSeconds <= 0 {
            remainingSeconds = totalSecondsForCurrentPhase
        }
        if phaseStartedAt == nil {
            phaseStartedAt = .now
        }
        let end = Date.now.addingTimeInterval(TimeInterval(remainingSeconds))
        targetEndDate = end
        isRunning = true

        requestNotificationPermissionIfNeeded()
        scheduleCompletionNotification(at: end)
        startTicker()
    }

    func pause() {
        guard isRunning else { return }
        syncWithClock()
        isRunning = false
        targetEndDate = nil
        stopTicker()
        cancelScheduledNotification()
    }

    func resetCurrentPhase() {
        BatongFeedback.lightTap(enabled: hapticsEnabled)
        isRunning = false
        targetEndDate = nil
        phaseStartedAt = nil
        stopTicker()
        cancelScheduledNotification()
        remainingSeconds = totalSecondsForCurrentPhase
    }

    func selectPhase(_ newPhase: PomodoroPhase) {
        BatongFeedback.lightTap(enabled: hapticsEnabled)
        isRunning = false
        targetEndDate = nil
        phaseStartedAt = nil
        stopTicker()
        cancelScheduledNotification()
        phase = newPhase
        remainingSeconds = totalSecondsForCurrentPhase
    }

    func skipToNextPhase() {
        BatongFeedback.lightTap(enabled: hapticsEnabled)
        isRunning = false
        targetEndDate = nil
        phaseStartedAt = nil
        stopTicker()
        cancelScheduledNotification()
        advancePhase(completedFocus: false)
    }

    /// Called when returning from background or on every timer tick
    func syncWithClock() {
        guard isRunning, let end = targetEndDate else { return }
        let diff = end.timeIntervalSinceNow
        if diff <= 0 {
            remainingSeconds = 0
            handlePhaseCompleted(at: end)
        } else {
            remainingSeconds = Int(ceil(diff))
        }
    }

    // MARK: - Private Completion & Ticker
    private func startTicker() {
        stopTicker()
        ticker = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.syncWithClock()
            }
        }
    }

    private func stopTicker() {
        ticker?.invalidate()
        ticker = nil
    }

    private func handlePhaseCompleted(at finishedDate: Date) {
        isRunning = false
        targetEndDate = nil
        stopTicker()
        cancelScheduledNotification()

        BatongFeedback.success(hapticsEnabled: hapticsEnabled, soundEnabled: false)
        if soundEnabled {
            AlarmSoundPlayer.shared.play(alarmSound)
        }

        if phase == .focus {
            recordCompletedPomodoro(endTime: finishedDate)
            completedCyclesInStreak += 1
            activeAlarmTitle = L10n.tr("alarm.modal.focus_title")
            activeAlarmSubtitle = L10n.tr("focus.toast.done", focusMinutes)
            advancePhase(completedFocus: true)
            if autoStartBreak {
                start()
            }
        } else {
            activeAlarmTitle = L10n.tr("alarm.modal.break_title")
            activeAlarmSubtitle = L10n.tr("focus.toast.break_done")
            advancePhase(completedFocus: false)
            if autoStartFocus {
                start()
            }
        }
    }

    private func advancePhase(completedFocus: Bool) {
        phaseStartedAt = nil
        switch phase {
        case .focus:
            if completedFocus && completedCyclesInStreak > 0 && completedCyclesInStreak % longBreakInterval == 0 {
                phase = .longBreak
            } else {
                phase = .shortBreak
            }
        case .shortBreak, .longBreak:
            phase = .focus
        }
        remainingSeconds = totalSecondsForCurrentPhase
    }

    private func recordCompletedPomodoro(endTime: Date) {
        guard let context = modelContext else { return }
        let duration = focusMinutes
        let start = phaseStartedAt ?? endTime.addingTimeInterval(TimeInterval(-duration * 60))

        var matchedTask: TodoItem?
        if let activeID = activeTaskID {
            let descriptor = FetchDescriptor<TodoItem>()
            matchedTask = (try? context.fetch(descriptor))?.first(where: { $0.id == activeID })
        }

        if let task = matchedTask {
            task.completedPomodoros += 1
        }

        let record = PomodoroRecord(
            taskTitleSnapshot: matchedTask?.title ?? L10n.tr("focus.free_focus"),
            listNameSnapshot: matchedTask?.list?.name ?? L10n.tr("focus.title"),
            listColorHexSnapshot: matchedTask?.list?.colorHex ?? "B7322B",
            startTime: start,
            endTime: endTime,
            durationMinutes: duration,
            isManualEntry: false,
            task: matchedTask
        )
        context.insert(record)
        try? context.save()
    }

    // MARK: - Local Notifications
    func requestNotificationPermissionIfNeeded() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    private func scheduleCompletionNotification(at endDate: Date) {
        cancelScheduledNotification()
        let interval = max(1, endDate.timeIntervalSinceNow)
        let content = UNMutableNotificationContent()
        if phase == .focus {
            content.title = L10n.tr("focus.notif.focus_title")
            content.body = L10n.tr("focus.notif.focus_body", focusMinutes)
        } else {
            content.title = L10n.tr("focus.notif.break_title")
            content.body = L10n.tr("focus.notif.break_body")
        }
        if soundEnabled {
            content.sound = alarmSound.notificationSound
        }

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let request = UNNotificationRequest(identifier: Self.notificationID, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    private func cancelScheduledNotification() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.notificationID])
    }
}
