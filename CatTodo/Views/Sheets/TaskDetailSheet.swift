import SwiftUI
import SwiftData

struct TaskDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(PomodoroStore.self) private var store
    @Query(sort: \TaskList.sortOrder) private var lists: [TaskList]

    @Bindable var item: TodoItem

    @State private var hasDueDate: Bool = false
    @State private var draftDueDate: Date = .now
    @State private var showDeleteConfirm: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Title & Notes Card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 10) {
                            Button {
                                item.isCompleted.toggle()
                                item.completedAt = item.isCompleted ? .now : nil
                                BatongFeedback.lightTap(enabled: store.hapticsEnabled)
                            } label: {
                                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 24))
                                    .foregroundStyle(item.isCompleted ? BatongTheme.eyeBlue : BatongTheme.inkMuted)
                            }

                            TextField(L10n.tr("task.detail.name_placeholder"), text: $item.title)
                                .font(BatongTheme.font(size: 18, weight: .semibold))
                                .foregroundStyle(BatongTheme.inkPrimary)
                        }

                        Divider().overlay(BatongTheme.hairline)

                        TextField(L10n.tr("task.detail.notes_placeholder"), text: $item.notes, axis: .vertical)
                            .font(BatongTheme.font(size: 14))
                            .foregroundStyle(BatongTheme.inkPrimary)
                            .lineLimit(3...6)
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 16).fill(BatongTheme.cardWhite))

                    // Pomodoro Estimation Card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            TomatoBadgeIcon(size: 15)
                            Text(L10n.tr("task.detail.pomo_goal"))
                                .font(BatongTheme.font(size: 15, weight: .semibold))
                                .foregroundStyle(BatongTheme.inkPrimary)
                            Spacer()
                            Text(L10n.tr("task.detail.pomo_progress", item.completedPomodoros, item.estimatedPomodoros))
                                .font(BatongTheme.numericFont(size: 13, weight: .medium))
                                .foregroundStyle(BatongTheme.inkSecondary)
                        }

                        Stepper(value: $item.estimatedPomodoros, in: 1...12) {
                            Text(L10n.tr("task.detail.pomo_estimate", item.estimatedPomodoros, item.estimatedPomodoros * store.focusMinutes))
                                .font(BatongTheme.font(size: 14))
                                .foregroundStyle(BatongTheme.inkPrimary)
                        }

                        Button {
                            try? modelContext.save()
                            dismiss()
                            store.startFocus(for: item)
                        } label: {
                            HStack {
                                Image(systemName: "play.fill")
                                Text(L10n.tr("task.detail.start_now"))
                                    .font(BatongTheme.font(size: 14, weight: .semibold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(RoundedRectangle(cornerRadius: 12).fill(BatongTheme.blanketRed))
                        }
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 16).fill(BatongTheme.cardWhite))

                    // List & Smart Attributes Card
                    VStack(spacing: 14) {
                        HStack {
                            Label(L10n.tr("task.detail.list"), systemImage: "folder")
                                .font(BatongTheme.font(size: 15))
                                .foregroundStyle(BatongTheme.inkPrimary)
                            Spacer()
                            Menu {
                                ForEach(lists) { list in
                                    Button {
                                        item.list = list
                                    } label: {
                                        Text(list.name)
                                    }
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(item.listColor)
                                        .frame(width: 9, height: 9)
                                    Text(item.listName)
                                        .font(BatongTheme.font(size: 14, weight: .medium))
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.system(size: 11))
                                }
                                .foregroundStyle(BatongTheme.eyeBlue)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(BatongTheme.creamBackground))
                            }
                        }

                        Divider().overlay(BatongTheme.hairline)

                        Toggle(isOn: $item.isInMyDay) {
                            Label(L10n.tr("task.detail.myday"), systemImage: "sun.max")
                                .font(BatongTheme.font(size: 15))
                                .foregroundStyle(BatongTheme.inkPrimary)
                        }
                        .tint(BatongTheme.eyeBlue)

                        Divider().overlay(BatongTheme.hairline)

                        Toggle(isOn: $item.isImportant) {
                            Label(L10n.tr("task.detail.important"), systemImage: "star")
                                .font(BatongTheme.font(size: 15))
                                .foregroundStyle(BatongTheme.inkPrimary)
                        }
                        .tint(BatongTheme.blanketRed)

                        Divider().overlay(BatongTheme.hairline)

                        Toggle(isOn: $hasDueDate) {
                            Label(L10n.tr("task.detail.due_toggle"), systemImage: "calendar")
                                .font(BatongTheme.font(size: 15))
                                .foregroundStyle(BatongTheme.inkPrimary)
                        }
                        .tint(BatongTheme.sageGreen)
                        .onChange(of: hasDueDate) { _, enabled in
                            item.dueDate = enabled ? draftDueDate : nil
                        }

                        if hasDueDate {
                            DatePicker(
                                L10n.tr("task.detail.due_date"),
                                selection: $draftDueDate,
                                displayedComponents: .date
                            )
                            .datePickerStyle(.compact)
                            .onChange(of: draftDueDate) { _, newDate in
                                item.dueDate = newDate
                            }
                        }
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 16).fill(BatongTheme.cardWhite))

                    // Delete Task Button
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        HStack {
                            Image(systemName: "trash")
                            Text(L10n.tr("task.context.delete"))
                                .font(BatongTheme.font(size: 15, weight: .medium))
                        }
                        .foregroundStyle(BatongTheme.blanketRed)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 16).fill(BatongTheme.cardWhite))
                    }
                }
                .padding(16)
            }
            .background(BatongTheme.creamBackground.ignoresSafeArea())
            .navigationTitle(L10n.tr("task.detail.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.tr("common.done")) {
                        if item.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            item.title = L10n.tr("common.untitled")
                        }
                        try? modelContext.save()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(BatongTheme.eyeBlue)
                }
            }
            .onAppear {
                if let existingDue = item.dueDate {
                    hasDueDate = true
                    draftDueDate = existingDue
                } else {
                    hasDueDate = false
                    draftDueDate = .now
                }
            }
            .confirmationDialog(L10n.tr("task.detail.delete_confirm"), isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button(L10n.tr("task.context.delete"), role: .destructive) {
                    if store.activeTaskID == item.id {
                        store.activeTaskID = nil
                    }
                    modelContext.delete(item)
                    try? modelContext.save()
                    dismiss()
                }
                Button(L10n.tr("common.cancel"), role: .cancel) {}
            }
        }
    }
}
