import SwiftUI
import SwiftData

struct PomodoroHistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \PomodoroRecord.endTime, order: .reverse) private var records: [PomodoroRecord]

    @State private var showManualSheet = false

    private struct DayGroup: Identifiable {
        let date: Date
        let items: [PomodoroRecord]
        var id: Date { date }
        var totalMinutes: Int { items.reduce(0) { $0 + $1.durationMinutes } }
    }

    private var groupedByDay: [DayGroup] {
        let cal = Calendar.current
        let dict = Dictionary(grouping: records) { record in
            cal.startOfDay(for: record.endTime)
        }
        return dict.keys.sorted(by: >).map { day in
            DayGroup(date: day, items: (dict[day] ?? []).sorted { $0.endTime > $1.endTime })
        }
    }

    var body: some View {
        Group {
            if records.isEmpty {
                ContentUnavailableView(
                    L10n.tr("history.empty_title"),
                    systemImage: "timer",
                    description: Text(L10n.tr("history.empty_desc"))
                )
            } else {
                List {
                    ForEach(groupedByDay) { group in
                        Section {
                            ForEach(group.items) { record in
                                recordRow(record)
                                    .listRowBackground(BatongTheme.cardWhite)
                            }
                            .onDelete { offsets in
                                for idx in offsets {
                                    modelContext.delete(group.items[idx])
                                }
                                try? modelContext.save()
                            }
                        } header: {
                            HStack {
                                Text(dayHeaderTitle(group.date))
                                    .font(BatongTheme.font(size: 13.5, weight: .semibold))
                                    .foregroundStyle(BatongTheme.inkPrimary)
                                Spacer()
                                Text(L10n.tr("history.day_summary", group.items.count, group.totalMinutes))
                                    .font(BatongTheme.font(size: 12))
                                    .foregroundStyle(BatongTheme.inkSecondary)
                            }
                            .textCase(nil)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
        .background(BatongTheme.creamBackground.ignoresSafeArea())
        .navigationTitle(L10n.tr("history.title"))
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                NavigationLink {
                    TimeAnalyticsView()
                } label: {
                    Image(systemName: "chart.bar.xaxis")
                        .foregroundStyle(BatongTheme.eyeBlue)
                }

                Button {
                    showManualSheet = true
                } label: {
                    Label(L10n.tr("history.add_manual"), systemImage: "plus")
                        .foregroundStyle(BatongTheme.blanketRed)
                }
            }
        }
        .sheet(isPresented: $showManualSheet) {
            ManualPomodoroEntrySheet()
        }
    }

    private func recordRow(_ record: PomodoroRecord) -> some View {
        HStack(spacing: 12) {
            TomatoBadgeIcon(size: 16)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(record.taskTitleSnapshot)
                        .font(BatongTheme.font(size: 15, weight: .medium))
                        .foregroundStyle(BatongTheme.inkPrimary)
                    if record.isManualEntry {
                        Text(L10n.tr("history.manual_badge"))
                            .font(BatongTheme.font(size: 10.5, weight: .medium))
                            .foregroundStyle(BatongTheme.eyeBlue)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(BatongTheme.eyeBlue.opacity(0.12)))
                    }
                }

                HStack(spacing: 6) {
                    Circle()
                        .fill(Color(hex: record.listColorHexSnapshot))
                        .frame(width: 7, height: 7)
                    Text(record.listNameSnapshot)
                        .font(BatongTheme.font(size: 12))
                        .foregroundStyle(BatongTheme.inkSecondary)
                    Text("·")
                        .foregroundStyle(BatongTheme.inkMuted)
                    Text("\(timeString(record.startTime)) - \(timeString(record.endTime))")
                        .font(BatongTheme.numericFont(size: 12, weight: .regular))
                        .foregroundStyle(BatongTheme.inkSecondary)
                }
            }

            Spacer()

            Text(L10n.formatDuration(record.durationMinutes))
                .font(BatongTheme.numericFont(size: 13.5, weight: .semibold))
                .foregroundStyle(BatongTheme.blanketRed)
        }
        .padding(.vertical, 4)
    }

    private func dayHeaderTitle(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return L10n.tr("date.today") }
        if cal.isDateInYesterday(date) { return L10n.tr("date.yesterday") }
        return L10n.formatDateHeader(date)
    }

    private func timeString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

// MARK: - Manual Pomodoro Entry Sheet
private struct ManualPomodoroEntrySheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(PomodoroStore.self) private var store
    @Query(sort: \TodoItem.sortOrder) private var tasks: [TodoItem]

    @State private var selectedTaskID: UUID?
    @State private var durationMinutes: Int = 25
    @State private var endTime: Date = .now

    var body: some View {
        NavigationStack {
            Form {
                Section(L10n.tr("history.manual.task_sec")) {
                    Picker(L10n.tr("history.manual.task"), selection: $selectedTaskID) {
                        Text(L10n.tr("focus.free_focus")).tag(UUID?.none)
                        ForEach(tasks) { task in
                            Text(task.title).tag(UUID?.some(task.id))
                        }
                    }
                }

                Section(L10n.tr("history.manual.time_sec")) {
                    Stepper(L10n.tr("history.manual.duration", durationMinutes), value: $durationMinutes, in: 5...120, step: 5)
                    DatePicker(L10n.tr("history.manual.end_time"), selection: $endTime, in: ...Date.now)
                }
            }
            .scrollContentBackground(.hidden)
            .background(BatongTheme.creamBackground)
            .navigationTitle(L10n.tr("history.manual.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.cancel")) { dismiss() }
                        .foregroundStyle(BatongTheme.inkSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.tr("common.save")) {
                        saveManualEntry()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(BatongTheme.blanketRed)
                }
            }
            .onAppear {
                durationMinutes = store.focusMinutes
            }
        }
    }

    private func saveManualEntry() {
        let matched = tasks.first(where: { $0.id == selectedTaskID })
        if let task = matched {
            task.completedPomodoros += 1
        }
        let start = endTime.addingTimeInterval(TimeInterval(-durationMinutes * 60))
        let record = PomodoroRecord(
            taskTitleSnapshot: matched?.title ?? "自由专注",
            listNameSnapshot: matched?.list?.name ?? "专注",
            listColorHexSnapshot: matched?.list?.colorHex ?? "B7322B",
            startTime: start,
            endTime: endTime,
            durationMinutes: durationMinutes,
            isManualEntry: true,
            task: matched
        )
        modelContext.insert(record)
        try? modelContext.save()
        BatongFeedback.success(hapticsEnabled: store.hapticsEnabled, soundEnabled: false)
    }
}
