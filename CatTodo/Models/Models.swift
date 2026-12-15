import Foundation
import SwiftData
import SwiftUI

@Model
final class TaskList {
    var id: UUID
    var name: String
    var colorHex: String
    var sortOrder: Int
    var createdAt: Date

    @Relationship(deleteRule: .nullify, inverse: \TodoItem.list)
    var items: [TodoItem] = []

    init(
        id: UUID = UUID(),
        name: String,
        colorHex: String,
        sortOrder: Int = 0,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.sortOrder = sortOrder
        self.createdAt = createdAt
    }

    var color: Color {
        Color(hex: colorHex)
    }
}

@Model
final class TodoItem {
    var id: UUID
    var title: String
    var notes: String
    var isCompleted: Bool
    var completedAt: Date?
    var isInMyDay: Bool
    var isImportant: Bool
    var dueDate: Date?
    var estimatedPomodoros: Int
    var completedPomodoros: Int
    var sortOrder: Int
    var createdAt: Date

    var list: TaskList?

    @Relationship(deleteRule: .nullify, inverse: \PomodoroRecord.task)
    var records: [PomodoroRecord] = []

    init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        isCompleted: Bool = false,
        completedAt: Date? = nil,
        isInMyDay: Bool = false,
        isImportant: Bool = false,
        dueDate: Date? = nil,
        estimatedPomodoros: Int = 1,
        completedPomodoros: Int = 0,
        sortOrder: Int = 0,
        createdAt: Date = .now,
        list: TaskList? = nil
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.isCompleted = isCompleted
        self.completedAt = completedAt
        self.isInMyDay = isInMyDay
        self.isImportant = isImportant
        self.dueDate = dueDate
        self.estimatedPomodoros = max(1, estimatedPomodoros)
        self.completedPomodoros = max(0, completedPomodoros)
        self.sortOrder = sortOrder
        self.createdAt = createdAt
        self.list = list
    }

    var listName: String {
        list?.name ?? L10n.tr("common.uncategorized")
    }

    var listColor: Color {
        list?.color ?? BatongTheme.eyeBlue
    }
}

@Model
final class PomodoroRecord {
    var id: UUID
    var taskTitleSnapshot: String
    var listNameSnapshot: String
    var listColorHexSnapshot: String
    var startTime: Date
    var endTime: Date
    var durationMinutes: Int
    var isManualEntry: Bool

    var task: TodoItem?

    init(
        id: UUID = UUID(),
        taskTitleSnapshot: String,
        listNameSnapshot: String = "专注",
        listColorHexSnapshot: String = "B7322B",
        startTime: Date,
        endTime: Date,
        durationMinutes: Int,
        isManualEntry: Bool = false,
        task: TodoItem? = nil
    ) {
        self.id = id
        self.taskTitleSnapshot = taskTitleSnapshot
        self.listNameSnapshot = listNameSnapshot
        self.listColorHexSnapshot = listColorHexSnapshot
        self.startTime = startTime
        self.endTime = endTime
        self.durationMinutes = durationMinutes
        self.isManualEntry = isManualEntry
        self.task = task
    }
}

// MARK: - Demo Seed Data (Matches Design Mockup Numbers Exactly)
enum SeedDataManager {
    private static let seededKey = "batong_has_seeded_v1"

    @MainActor
    static func seedIfNeeded(context: ModelContext) {
        guard !UserDefaults.standard.bool(forKey: seededKey) else { return }
        let descriptor = FetchDescriptor<TaskList>()
        let existingCount = (try? context.fetchCount(descriptor)) ?? 0
        if existingCount == 0 {
            insertDemoData(context: context)
        }
        UserDefaults.standard.set(true, forKey: seededKey)
    }

    @MainActor
    static func resetToDemoData(context: ModelContext) {
        try? context.delete(model: PomodoroRecord.self)
        try? context.delete(model: TodoItem.self)
        try? context.delete(model: TaskList.self)
        try? context.save()
        insertDemoData(context: context)
        UserDefaults.standard.set(true, forKey: seededKey)
    }

    @MainActor
    private static func insertDemoData(context: ModelContext) {
        let now = Date.now
        let calendar = Calendar.current
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: now)
        let inThreeDays = calendar.date(byAdding: .day, value: 3, to: now)

        // 4 Custom Lists: 工作 (4), 学习 (3), 八筒 (2), 购物 (3) -> Total 12 tasks
        let workList = TaskList(name: "工作", colorHex: "3B6D9E", sortOrder: 0)
        let studyList = TaskList(name: "学习", colorHex: "3A764F", sortOrder: 1)
        let catList = TaskList(name: "八筒", colorHex: "7F7569", sortOrder: 2)
        let shopList = TaskList(name: "购物", colorHex: "B7322B", sortOrder: 3)

        [workList, studyList, catList, shopList].forEach { context.insert($0) }

        // 5 "My Day" tasks matching Screen 1:
        let t1 = TodoItem(
            title: "回复上午的工作邮件",
            isCompleted: true,
            completedAt: now.addingTimeInterval(-7200),
            isInMyDay: true,
            estimatedPomodoros: 1,
            completedPomodoros: 1,
            sortOrder: 0,
            createdAt: now.addingTimeInterval(-14400),
            list: workList
        )
        let t2 = TodoItem(
            title: "学习 1 小时",
            notes: "阅读 SwiftUI 动画与绘本视觉排版章节",
            isCompleted: false,
            isInMyDay: true,
            isImportant: true,
            estimatedPomodoros: 3,
            completedPomodoros: 1,
            sortOrder: 1,
            createdAt: now.addingTimeInterval(-12000),
            list: studyList
        )
        let t3 = TodoItem(
            title: "给八筒换猫砂",
            notes: "顺便清理猫砂垫和补充除臭颗粒",
            isCompleted: false,
            isInMyDay: true,
            estimatedPomodoros: 1,
            completedPomodoros: 0,
            sortOrder: 2,
            createdAt: now.addingTimeInterval(-10000),
            list: catList
        )
        let t4 = TodoItem(
            title: "整理本周计划",
            isCompleted: false,
            isInMyDay: true,
            isImportant: true,
            dueDate: now,
            estimatedPomodoros: 2,
            completedPomodoros: 0,
            sortOrder: 3,
            createdAt: now.addingTimeInterval(-8000),
            list: workList
        )
        let t5 = TodoItem(
            title: "下单猫粮和冻干",
            notes: "八筒爱吃的兔肉冻干快见底了",
            isCompleted: false,
            isInMyDay: true,
            estimatedPomodoros: 1,
            completedPomodoros: 0,
            sortOrder: 4,
            createdAt: now.addingTimeInterval(-6000),
            list: shopList
        )

        // Additional tasks across lists so counts match Screen 3 (Important=2, Planned=3, Total=12):
        let t6 = TodoItem(
            title: "准备周五产品评审文稿",
            dueDate: inThreeDays,
            estimatedPomodoros: 3,
            completedPomodoros: 1,
            sortOrder: 5,
            createdAt: now.addingTimeInterval(-5000),
            list: workList
        )
        let t7 = TodoItem(
            title: "归档上月报销发票",
            estimatedPomodoros: 1,
            completedPomodoros: 0,
            sortOrder: 6,
            createdAt: now.addingTimeInterval(-4500),
            list: workList
        )
        let t8 = TodoItem(
            title: "练习英语听力 30 分钟",
            estimatedPomodoros: 1,
            completedPomodoros: 0,
            sortOrder: 7,
            createdAt: now.addingTimeInterval(-4000),
            list: studyList
        )
        let t9 = TodoItem(
            title: "整理读书笔记思维导图",
            estimatedPomodoros: 2,
            completedPomodoros: 0,
            sortOrder: 8,
            createdAt: now.addingTimeInterval(-3500),
            list: studyList
        )
        let t10 = TodoItem(
            title: "预约八筒年度体检与疫苗",
            dueDate: tomorrow,
            estimatedPomodoros: 1,
            completedPomodoros: 0,
            sortOrder: 9,
            createdAt: now.addingTimeInterval(-3000),
            list: catList
        )
        let t11 = TodoItem(
            title: "买新的红格子沙发盖毯",
            estimatedPomodoros: 1,
            completedPomodoros: 0,
            sortOrder: 10,
            createdAt: now.addingTimeInterval(-2500),
            list: shopList
        )
        let t12 = TodoItem(
            title: "补充咖啡豆与滤纸",
            estimatedPomodoros: 1,
            completedPomodoros: 0,
            sortOrder: 11,
            createdAt: now.addingTimeInterval(-2000),
            list: shopList
        )

        [t1, t2, t3, t4, t5, t6, t7, t8, t9, t10, t11, t12].forEach { context.insert($0) }

        // 3 Pomodoro records today = 75 minutes (matching "今日 3 个番茄 · 75 分钟" & "番茄记录 3")
        let r1End = now.addingTimeInterval(-9000)
        let r1 = PomodoroRecord(
            taskTitleSnapshot: t1.title,
            listNameSnapshot: "工作",
            listColorHexSnapshot: "3B6D9E",
            startTime: r1End.addingTimeInterval(-25 * 60),
            endTime: r1End,
            durationMinutes: 25,
            task: t1
        )

        let r2End = now.addingTimeInterval(-5400)
        let r2 = PomodoroRecord(
            taskTitleSnapshot: t6.title,
            listNameSnapshot: "工作",
            listColorHexSnapshot: "3B6D9E",
            startTime: r2End.addingTimeInterval(-25 * 60),
            endTime: r2End,
            durationMinutes: 25,
            task: t6
        )

        let r3End = now.addingTimeInterval(-2400)
        let r3 = PomodoroRecord(
            taskTitleSnapshot: t2.title,
            listNameSnapshot: "学习",
            listColorHexSnapshot: "3A764F",
            startTime: r3End.addingTimeInterval(-25 * 60),
            endTime: r3End,
            durationMinutes: 25,
            task: t2
        )

        // Add historical multi-day records across the past week so stacked Screen Time chart looks rich immediately
        let pastSeeds: [(daysAgo: Int, title: String, listName: String, hex: String, mins: Int)] = [
            (1, "阅读设计系统指南", "学习", "3A764F", 25),
            (1, "准备周五产品评审文稿", "工作", "3B6D9E", 25),
            (1, "给八筒梳毛剪指甲", "八筒", "7F7569", 25),
            (2, "整理本周计划", "工作", "3B6D9E", 50),
            (2, "练习英语听力 30 分钟", "学习", "3A764F", 25),
            (3, "学习 1 小时", "学习", "3A764F", 50),
            (3, "下单猫粮和冻干", "购物", "B7322B", 25),
            (4, "准备周五产品评审文稿", "工作", "3B6D9E", 50),
            (4, "整理读书笔记思维导图", "学习", "3A764F", 25),
            (5, "归档上月报销发票", "工作", "3B6D9E", 25),
            (5, "预约八筒年度体检与疫苗", "八筒", "7F7569", 25)
        ]

        for (idx, seed) in pastSeeds.enumerated() {
            if let day = calendar.date(byAdding: .day, value: -seed.daysAgo, to: now) {
                let end = day.addingTimeInterval(TimeInterval(-1800 * (idx % 3 + 1)))
                let rec = PomodoroRecord(
                    taskTitleSnapshot: seed.title,
                    listNameSnapshot: seed.listName,
                    listColorHexSnapshot: seed.hex,
                    startTime: end.addingTimeInterval(TimeInterval(-seed.mins * 60)),
                    endTime: end,
                    durationMinutes: seed.mins
                )
                context.insert(rec)
            }
        }

        [r1, r2, r3].forEach { context.insert($0) }
        try? context.save()
    }
}
