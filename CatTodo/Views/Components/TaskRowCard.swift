import SwiftUI
import SwiftData

struct TaskRowCard: View {
    @Environment(PomodoroStore.self) private var store
    @Environment(\.modelContext) private var modelContext

    let item: TodoItem
    var onTapCard: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            // Left Checkbox
            Button {
                toggleCompletion()
            } label: {
                ZStack {
                    if item.isCompleted {
                        Circle()
                            .fill(BatongTheme.eyeBlue)
                            .frame(width: 24, height: 24)
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                    } else {
                        Circle()
                            .strokeBorder(Color(hex: "B8B5AE"), lineWidth: 1.6)
                            .frame(width: 24, height: 24)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Middle Title & Subtitle
            Button {
                onTapCard()
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 5) {
                        Text(item.title)
                            .font(BatongTheme.font(size: 15.5, weight: .medium))
                            .foregroundStyle(item.isCompleted ? BatongTheme.inkSecondary : BatongTheme.inkPrimary)
                            .strikethrough(item.isCompleted, color: BatongTheme.inkSecondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        if item.isImportant && !item.isCompleted {
                            Image(systemName: "star.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(BatongTheme.blanketRed.opacity(0.85))
                        }
                    }

                    HStack(spacing: 5) {
                        Text(item.listName)
                            .font(BatongTheme.font(size: 12, weight: .regular))
                            .foregroundStyle(BatongTheme.inkSecondary)

                        Text("·")
                            .font(BatongTheme.font(size: 12, weight: .bold))
                            .foregroundStyle(BatongTheme.inkMuted)

                        TomatoBadgeIcon(size: 11)

                        Text("\(item.completedPomodoros)/\(item.estimatedPomodoros)")
                            .font(BatongTheme.numericFont(size: 12, weight: .medium))
                            .foregroundStyle(BatongTheme.inkSecondary)

                        if let due = item.dueDate {
                            Text("·")
                                .font(BatongTheme.font(size: 12, weight: .bold))
                                .foregroundStyle(BatongTheme.inkMuted)
                            Text(L10n.formatShortDue(due))
                                .font(BatongTheme.font(size: 11, weight: .regular))
                                .foregroundStyle(Calendar.current.isDateInToday(due) ? BatongTheme.eyeBlue : BatongTheme.inkSecondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Right Focus Shortcut Button
            Button {
                store.startFocus(for: item)
            } label: {
                Image(systemName: "timer")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(BatongTheme.blanketRed)
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("去专注此任务")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(BatongTheme.cardWhite)
                .shadow(color: .black.opacity(0.025), radius: 4, y: 2)
        )
        .contextMenu {
            Button {
                store.startFocus(for: item)
            } label: {
                Label(L10n.tr("task.context.focus"), systemImage: "timer")
            }

            Button {
                item.isImportant.toggle()
                try? modelContext.save()
            } label: {
                Label(
                    item.isImportant ? L10n.tr("task.context.unstar") : L10n.tr("task.context.star"),
                    systemImage: item.isImportant ? "star.slash" : "star"
                )
            }

            Button {
                item.isInMyDay.toggle()
                try? modelContext.save()
            } label: {
                Label(
                    item.isInMyDay ? L10n.tr("task.context.remove_myday") : L10n.tr("task.context.add_myday"),
                    systemImage: "sun.max"
                )
            }

            Divider()

            Button(role: .destructive) {
                if store.activeTaskID == item.id {
                    store.activeTaskID = nil
                }
                modelContext.delete(item)
                try? modelContext.save()
            } label: {
                Label(L10n.tr("task.context.delete"), systemImage: "trash")
            }
        }
    }

    private func toggleCompletion() {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
            item.isCompleted.toggle()
            item.completedAt = item.isCompleted ? .now : nil
            try? modelContext.save()
        }
        BatongFeedback.lightTap(enabled: store.hapticsEnabled)
    }

    private static func shortDueText(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "今天" }
        if cal.isDateInTomorrow(date) { return "明天" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日"
        return formatter.string(from: date)
    }
}

/// Crisp vector tomato icon matching the red tomato dot in the mockup
struct TomatoBadgeIcon: View {
    var size: CGFloat = 12

    var body: some View {
        ZStack(alignment: .top) {
            Circle()
                .fill(BatongTheme.blanketRed)
                .frame(width: size * 0.88, height: size * 0.84)
                .offset(y: size * 0.1)

            Capsule()
                .fill(BatongTheme.sageGreen)
                .frame(width: size * 0.44, height: size * 0.2)
        }
        .frame(width: size, height: size)
    }
}
