import Foundation
import Observation
import UserNotifications
import UIKit

/// 番茄钟：按结束时间计时，切到后台再回来也准；结束时发本地通知。
@Observable
final class PomodoroTimer {
    enum Phase { case focus, rest }
    enum Status { case idle, running, paused }

    private(set) var phase: Phase = .focus
    private(set) var status: Status = .idle
    private(set) var remaining: TimeInterval
    /// 刚完成一个番茄的时间，用来让八筒开心几秒
    private(set) var justFinishedAt: Date?

    var focusMinutes = 25
    var restMinutes = 5

    /// 专注结束时回调（参数：专注分钟数）
    var onFocusComplete: ((Int) -> Void)?

    private var endDate: Date?
    private var ticker: Timer?
    private let notificationID = "cattodo.pomodoro.end"

    init() {
        remaining = TimeInterval(25 * 60)
    }

    var total: TimeInterval {
        TimeInterval((phase == .focus ? focusMinutes : restMinutes) * 60)
    }

    var progress: Double {
        total > 0 ? 1 - remaining / total : 0
    }

    var timeText: String {
        let seconds = Int(remaining.rounded(.up))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    // MARK: - 控制

    func start() {
        guard status != .running else { return }
        justFinishedAt = nil
        endDate = Date().addingTimeInterval(remaining)
        status = .running
        startTicker()
        scheduleNotification()
    }

    func pause() {
        guard status == .running else { return }
        tick()
        endDate = nil
        status = .paused
        stopTicker()
        cancelNotification()
    }

    func toggle() {
        status == .running ? pause() : start()
    }

    func reset() {
        stopTicker()
        cancelNotification()
        endDate = nil
        status = .idle
        remaining = total
    }

    /// 跳过休息，直接回到专注
    func skipRest() {
        guard phase == .rest else { return }
        phase = .focus
        reset()
    }

    /// 从后台回来时调用，补算剩余时间
    func refresh() {
        tick()
    }

    // MARK: - 内部

    private func startTicker() {
        stopTicker()
        let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    private func stopTicker() {
        ticker?.invalidate()
        ticker = nil
    }

    private func tick() {
        guard let endDate else { return }
        remaining = max(0, endDate.timeIntervalSinceNow)
        if remaining <= 0 { finish() }
    }

    private func finish() {
        stopTicker()
        endDate = nil
        status = .idle
        if phase == .focus {
            onFocusComplete?(focusMinutes)
            justFinishedAt = Date()
            phase = .rest
        } else {
            phase = .focus
        }
        remaining = total
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func scheduleNotification() {
        guard let endDate else { return }
        let center = UNUserNotificationCenter.current()
        let isFocus = phase == .focus
        let interval = max(1, endDate.timeIntervalSinceNow)
        let id = notificationID
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = isFocus ? "专注完成 🐟" : "休息结束"
            content.body = isFocus ? "八筒奖励你一条小鱼干，休息一下吧～" : "八筒伸完懒腰了，继续加油！"
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
            center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
    }

    private func cancelNotification() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [notificationID])
    }
}
