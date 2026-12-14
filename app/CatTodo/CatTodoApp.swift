import SwiftUI

@main
struct CatTodoApp: App {
    @State private var store = TodoStore()
    @State private var timer = PomodoroTimer()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .environment(timer)
        }
    }
}
