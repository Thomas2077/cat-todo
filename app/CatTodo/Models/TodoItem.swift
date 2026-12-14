import Foundation

struct TodoItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var isDone = false
    /// 这件事上完成的番茄数（小鱼干）
    var fish = 0
    var createdAt = Date()
    var doneAt: Date?
}

struct FocusSession: Identifiable, Codable, Equatable {
    var id = UUID()
    var date: Date
    var minutes: Int
    var todoID: UUID?
}

struct DayBar: Identifiable {
    let id: Int
    let label: String
    let minutes: Int
    let isToday: Bool
}
