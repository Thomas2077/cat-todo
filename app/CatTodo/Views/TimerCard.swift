import SwiftUI

struct TimerCard: View {
    @Environment(TodoStore.self) private var store
    @Environment(PomodoroTimer.self) private var timer
    @State private var celebrating = false

    private var mood: BatongMood {
        if celebrating { return .happy }
        switch (timer.phase, timer.status) {
        case (.rest, _): return .sleep
        case (.focus, .running): return .focus
        default: return .play
        }
    }

    private var bubbleText: String {
        switch mood {
        case .happy: return "奖励你一条小鱼干！"
        case .sleep: return "八筒眯一会儿，你也歇歇"
        case .focus: return "八筒在旁边盯着你哦"
        default: return timer.status == .paused ? "八筒歪头等你回来" : "准备好了就开始吧"
        }
    }

    private var caption: String {
        if timer.phase == .rest { return "休息 · \(timer.restMinutes) 分钟" }
        if let todo = store.currentTodo { return "专注 · \(todo.title)" }
        return "专注 · 点右边的待办来选一件事"
    }

    private var primaryTitle: String {
        switch timer.status {
        case .running: return "暂停"
        case .paused: return "继续"
        case .idle: return timer.phase == .rest ? "开始休息" : "开始专注"
        }
    }

    var body: some View {
        VStack(spacing: 14) {
            Text(bubbleText)
                .font(.subheadline)
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Capsule().fill(Palette.bubble))
                .overlay(alignment: .bottom) {
                    BubbleTail().fill(Palette.bubble)
                        .frame(width: 12, height: 7)
                        .offset(y: 6)
                }
                .animation(.easeInOut, value: bubbleText)

            BatongView(mood: mood, size: 260)
                .id(mood)
                .transition(.opacity)

            Text(caption)
                .font(.subheadline)
                .foregroundStyle(Palette.subInk)
                .lineLimit(1)

            Text(timer.timeText)
                .font(.system(size: 64, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Palette.ink)
                .contentTransition(.numericText())

            HStack(spacing: 12) {
                Button(primaryTitle) { timer.toggle() }
                    .buttonStyle(PillButtonStyle(primary: true))
                if timer.phase == .rest && timer.status == .idle {
                    Button("跳过") { timer.skipRest() }
                        .buttonStyle(PillButtonStyle(primary: false))
                } else {
                    Button("重置") { timer.reset() }
                        .buttonStyle(PillButtonStyle(primary: false))
                }
            }
        }
        .padding(.vertical, 20)
        .card()
        .frame(maxWidth: .infinity)
        .onChange(of: timer.justFinishedAt) { _, finishedAt in
            guard finishedAt != nil else { return }
            withAnimation { celebrating = true }
            Task {
                try? await Task.sleep(nanoseconds: 4_000_000_000)
                withAnimation { celebrating = false }
            }
        }
    }
}

struct PillButtonStyle: ButtonStyle {
    var primary: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold, design: .rounded))
            .foregroundStyle(primary ? Color.white : Palette.ink)
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
            .background(
                Capsule().fill(primary ? Palette.accent : Palette.secondaryButton)
                    .shadow(color: primary ? Palette.accent.opacity(0.35) : .clear, radius: 8, y: 4)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

private struct BubbleTail: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: rect.minX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            p.closeSubpath()
        }
    }
}
