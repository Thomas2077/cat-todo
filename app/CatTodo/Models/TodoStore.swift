import Foundation
import Observation

/// 待办 + 专注记录，存在 UserDefaults 里（本地，不联网）。
@Observable
final class TodoStore {
    private(set) var todos: [TodoItem] = []
    private(set) var sessions: [FocusSession] = []
    /// 当前专注的任务
    private(set) var currentTodoID: UUID?

    private let defaults: UserDefaults
    private let storageKey = "cattodo.snapshot.v1"
    private let calendar = Calendar.current

    private struct Snapshot: Codable {
        var todos: [TodoItem]
        var sessions: [FocusSession]
        var currentTodoID: UUID?
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: storageKey),
           let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) {
            todos = snapshot.todos
            sessions = snapshot.sessions
            currentTodoID = snapshot.currentTodoID
        } else {
            todos = [
                TodoItem(title: "背 30 个单词"),
                TodoItem(title: "写周报"),
                TodoItem(title: "给八筒铲屎"),
            ]
            currentTodoID = todos[1].id
        }
    }

    // MARK: - 待办

    var currentTodo: TodoItem? {
        guard let currentTodoID else { return nil }
        return todos.first { $0.id == currentTodoID }
    }

    func add(_ title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let item = TodoItem(title: trimmed)
        todos.append(item)
        if currentTodo == nil || currentTodo?.isDone == true {
            currentTodoID = item.id
        }
        save()
    }

    func toggle(_ id: UUID) {
        guard let index = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[index].isDone.toggle()
        todos[index].doneAt = todos[index].isDone ? Date() : nil
        if todos[index].isDone, currentTodoID == id {
            currentTodoID = todos.first(where: { !$0.isDone })?.id
        }
        save()
    }

    func delete(_ id: UUID) {
        todos.removeAll { $0.id == id }
        if currentTodoID == id {
            currentTodoID = todos.first(where: { !$0.isDone })?.id
        }
        save()
    }

    func select(_ id: UUID) {
        guard let item = todos.first(where: { $0.id == id }), !item.isDone else { return }
        currentTodoID = (currentTodoID == id) ? nil : id
        save()
    }

    // MARK: - 专注记录

    func recordFocus(minutes: Int) {
        sessions.append(FocusSession(date: Date(), minutes: minutes, todoID: currentTodoID))
        if let currentTodoID, let index = todos.firstIndex(where: { $0.id == currentTodoID }) {
            todos[index].fish += 1
        }
        save()
    }

    var todayMinutes: Int { minutes(on: Date()) }

    var todayPomodoros: Int {
        sessions.filter { calendar.isDateInToday($0.date) }.count
    }

    var todayDoneCount: Int {
        todos.filter { item in
            guard item.isDone, let doneAt = item.doneAt else { return false }
            return calendar.isDateInToday(doneAt)
        }.count
    }

    func minutes(on day: Date) -> Int {
        sessions
            .filter { calendar.isDate($0.date, inSameDayAs: day) }
            .reduce(0) { $0 + $1.minutes }
    }

    /// 最近 7 天（含今天）每天的专注分钟
    var weekBars: [DayBar] {
        let names = ["日", "一", "二", "三", "四", "五", "六"]
        let today = calendar.startOfDay(for: Date())
        return (0..<7).reversed().compactMap { offset -> DayBar? in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let weekday = calendar.component(.weekday, from: day)
            return DayBar(id: 6 - offset,
                          label: offset == 0 ? "今天" : names[weekday - 1],
                          minutes: minutes(on: day),
                          isToday: offset == 0)
        }
    }

    // MARK: - 存储

    private func save() {
        let snapshot = Snapshot(todos: todos, sessions: sessions, currentTodoID: currentTodoID)
        if let data = try? JSONEncoder().encode(snapshot) {
            defaults.set(data, forKey: storageKey)
        }
    }
}
