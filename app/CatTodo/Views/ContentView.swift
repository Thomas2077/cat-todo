import SwiftUI

struct ContentView: View {
    @Environment(TodoStore.self) private var store
    @Environment(PomodoroTimer.self) private var timer
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            Palette.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HeaderView()
                    if sizeClass == .regular {
                        HStack(alignment: .top, spacing: 20) {
                            TimerCard()
                            VStack(spacing: 20) {
                                TodoCard()
                                StatsCard()
                            }
                        }
                    } else {
                        TimerCard()
                        TodoCard()
                        StatsCard()
                    }
                }
                .padding(.horizontal, sizeClass == .regular ? 32 : 16)
                .padding(.vertical, 12)
                .frame(maxWidth: 1100)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .onAppear {
            timer.onFocusComplete = { [store] minutes in
                store.recordFocus(minutes: minutes)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { timer.refresh() }
        }
    }
}

private struct HeaderView: View {
    var body: some View {
        HStack(spacing: 12) {
            BatongView(mood: .idle, size: 48)
                .frame(width: 48, height: 44)
                .clipped()
            VStack(alignment: .leading, spacing: 2) {
                Text("八筒专注")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.ink)
                Text("和八筒一起，一个番茄一条小鱼干")
                    .font(.subheadline)
                    .foregroundStyle(Palette.subInk)
            }
            Spacer()
        }
        .padding(.top, 8)
    }
}

#Preview {
    ContentView()
        .environment(TodoStore(defaults: UserDefaults(suiteName: "preview")!))
        .environment(PomodoroTimer())
}
