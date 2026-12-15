import SwiftUI
import SwiftData

@main
struct CatTodoApp: App {
    @State private var pomodoroStore = PomodoroStore()
    @Environment(\.scenePhase) private var scenePhase

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            TaskList.self,
            TodoItem.self,
            PomodoroRecord.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("无法初始化八筒 To Do 本地数据库: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .id(pomodoroStore.appLanguage.rawValue)
                .environment(pomodoroStore)
                .environment(\.locale, pomodoroStore.appLanguage.locale)
                .preferredColorScheme(.light)
                .onAppear {
                    let context = sharedModelContainer.mainContext
                    pomodoroStore.modelContext = context
                    SeedDataManager.seedIfNeeded(context: context)
                    ensureInitialActiveTask(context: context)
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        pomodoroStore.syncWithClock()
                    }
                }
        }
        .modelContainer(sharedModelContainer)
    }

    @MainActor
    private func ensureInitialActiveTask(context: ModelContext) {
        guard pomodoroStore.activeTaskID == nil else { return }
        let descriptor = FetchDescriptor<TodoItem>(sortBy: [SortDescriptor(\.sortOrder)])
        if let tasks = try? context.fetch(descriptor) {
            if let studyTask = tasks.first(where: { $0.title.contains("学习") && !$0.isCompleted }) {
                pomodoroStore.activeTaskID = studyTask.id
            } else if let firstOpen = tasks.first(where: { $0.isInMyDay && !$0.isCompleted }) {
                pomodoroStore.activeTaskID = firstOpen.id
            }
        }
    }
}
