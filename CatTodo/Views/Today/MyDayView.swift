import SwiftUI
import SwiftData

enum MyDaySortOption: String, CaseIterable {
    case manual
    case importantFirst
    case estimatedDesc

    var title: String {
        switch self {
        case .manual: return L10n.tr("myday.sort.manual")
        case .importantFirst: return L10n.tr("myday.sort.important")
        case .estimatedDesc: return L10n.tr("myday.sort.estimated")
        }
    }
}

struct MyDayView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(PomodoroStore.self) private var store

    @Query(sort: \TodoItem.sortOrder) private var allTasks: [TodoItem]
    @Query(sort: \TaskList.sortOrder) private var lists: [TaskList]

    @State private var newTaskTitle: String = ""
    @State private var editingTask: TodoItem?
    @State private var showCompleted: Bool = true
    @State private var sortOption: MyDaySortOption = .manual
    @State private var showImportSheet: Bool = false
    @State private var showVoiceAddSheet: Bool = false
    @FocusState private var isAddFieldFocused: Bool

    private var myDayTasksAll: [TodoItem] {
        allTasks.filter { $0.isInMyDay }
    }

    private var completedCount: Int {
        myDayTasksAll.filter { $0.isCompleted }.count
    }

    private var totalCount: Int {
        myDayTasksAll.count
    }

    private var progressRatio: CGFloat {
        guard totalCount > 0 else { return 0 }
        return CGFloat(completedCount) / CGFloat(totalCount)
    }

    private var displayedTasks: [TodoItem] {
        let filtered = showCompleted ? myDayTasksAll : myDayTasksAll.filter { !$0.isCompleted }
        switch sortOption {
        case .manual:
            return filtered.sorted { lhs, rhs in
                if lhs.sortOrder != rhs.sortOrder { return lhs.sortOrder < rhs.sortOrder }
                return lhs.createdAt < rhs.createdAt
            }
        case .importantFirst:
            return filtered.sorted { lhs, rhs in
                if lhs.isCompleted != rhs.isCompleted { return !lhs.isCompleted }
                if lhs.isImportant != rhs.isImportant { return lhs.isImportant }
                return lhs.sortOrder < rhs.sortOrder
            }
        case .estimatedDesc:
            return filtered.sorted { lhs, rhs in
                if lhs.isCompleted != rhs.isCompleted { return !lhs.isCompleted }
                if lhs.estimatedPomodoros != rhs.estimatedPomodoros {
                    return lhs.estimatedPomodoros > rhs.estimatedPomodoros
                }
                return lhs.sortOrder < rhs.sortOrder
            }
        }
    }

    private var todayDateString: String {
        L10n.formatDateHeader(.now)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                bannerHeader

                VStack(alignment: .leading, spacing: 12) {
                    // Date & Title
                    VStack(alignment: .leading, spacing: 3) {
                        Text(todayDateString)
                            .font(BatongTheme.font(size: 13, weight: .medium))
                            .foregroundStyle(BatongTheme.inkSecondary)

                        Text(L10n.tr("myday.title"))
                            .font(BatongTheme.font(size: 28, weight: .bold))
                            .foregroundStyle(BatongTheme.inkPrimary)
                    }

                    // Progress Bar
                    HStack(spacing: 12) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(BatongTheme.warmSlot)
                                Capsule()
                                    .fill(BatongTheme.eyeBlue)
                                    .frame(width: max(progressRatio > 0 ? 12 : 0, geo.size.width * progressRatio))
                                    .animation(.spring(response: 0.35, dampingFraction: 0.85), value: progressRatio)
                            }
                        }
                        .frame(height: 6)

                        Text("\(completedCount)/\(totalCount)")
                            .font(BatongTheme.numericFont(size: 13, weight: .semibold))
                            .foregroundStyle(BatongTheme.inkSecondary)
                    }

                    // Quick Add Input Card
                    quickAddBar

                    // Task Cards
                    if displayedTasks.isEmpty {
                        emptyStateView
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(displayedTasks) { item in
                                TaskRowCard(item: item) {
                                    editingTask = item
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .background(BatongTheme.creamBackground.ignoresSafeArea())
        .sheet(item: $editingTask) { task in
            TaskDetailSheet(item: task)
        }
        .sheet(isPresented: $showImportSheet) {
            ImportToMyDaySheet()
        }
        .sheet(isPresented: $showVoiceAddSheet) {
            VoiceAddTaskSheet()
        }
    }

    private var bannerHeader: some View {
        ZStack {
            Image("batong_banner")
                .resizable()
                .scaledToFill()
                .frame(height: 196)
                .frame(maxWidth: .infinity)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            VStack {
                HStack {
                    Spacer()
                    Menu {
                        Button {
                            withAnimation { showCompleted.toggle() }
                        } label: {
                            Label(
                                showCompleted ? L10n.tr("myday.menu.hide_done") : L10n.tr("myday.menu.show_done"),
                                systemImage: showCompleted ? "eye.slash" : "eye"
                            )
                        }

                        Menu(L10n.tr("myday.menu.sort", sortOption.title)) {
                            ForEach(MyDaySortOption.allCases, id: \.self) { option in
                                Button {
                                    withAnimation { sortOption = option }
                                } label: {
                                    if sortOption == option {
                                        Label(option.title, systemImage: "checkmark")
                                    } else {
                                        Text(option.title)
                                    }
                                }
                            }
                        }

                        Divider()

                        Button {
                            showImportSheet = true
                        } label: {
                            Label(L10n.tr("myday.menu.import"), systemImage: "tray.and.arrow.down")
                        }
                    } label: {
                        Circle()
                            .fill(Color.white.opacity(0.92))
                            .frame(width: 34, height: 34)
                            .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                            .overlay(
                                Image(systemName: "ellipsis")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(BatongTheme.inkPrimary)
                            )
                    }
                }

                Spacer()

                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: store.isRunning ? (store.phase == .focus ? "flame.fill" : "moon.zzz.fill") : "pawprint.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(store.isRunning && store.phase == .focus ? Color(hex: "FFD166") : .white)
                        Text(store.bannerStatusText)
                            .font(BatongTheme.font(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.black.opacity(0.58)))

                    Spacer()
                }
            }
            .padding(14)
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
    }

    private var quickAddBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "plus")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(isAddFieldFocused ? BatongTheme.eyeBlue : BatongTheme.inkSecondary)

            TextField(L10n.tr("myday.quick_add"), text: $newTaskTitle)
                .font(BatongTheme.font(size: 15))
                .foregroundStyle(BatongTheme.inkPrimary)
                .focused($isAddFieldFocused)
                .submitLabel(.done)
                .onSubmit {
                    addQuickTask()
                }

            if !newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Button {
                    addQuickTask()
                } label: {
                    Text(L10n.tr("common.add"))
                        .font(BatongTheme.font(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(BatongTheme.eyeBlue))
                }
            } else {
                Button {
                    BatongFeedback.lightTap(enabled: store.hapticsEnabled)
                    showVoiceAddSheet = true
                } label: {
                    Image(systemName: "mic.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(BatongTheme.eyeBlue)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(BatongTheme.eyeBlue.opacity(0.12)))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.tr("voice.title"))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(BatongTheme.cardWhite)
                .shadow(color: .black.opacity(0.025), radius: 4, y: 2)
        )
    }

    private var emptyStateView: some View {
        VStack(spacing: 10) {
            Image("batong_avatar")
                .resizable()
                .scaledToFill()
                .frame(width: 64, height: 64)
                .clipShape(Circle())
                .opacity(0.9)

            Text(totalCount == 0 ? L10n.tr("myday.empty.zero_title") : L10n.tr("myday.empty.done_title"))
                .font(BatongTheme.font(size: 15, weight: .semibold))
                .foregroundStyle(BatongTheme.inkPrimary)

            Text(totalCount == 0 ? L10n.tr("myday.empty.zero_desc") : L10n.tr("myday.empty.done_desc"))
                .font(BatongTheme.font(size: 13))
                .foregroundStyle(BatongTheme.inkSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }

    private func addQuickTask() {
        let trimmed = newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let nextOrder = (allTasks.map(\.sortOrder).max() ?? 0) + 1
        let defaultList = lists.first
        let item = TodoItem(
            title: trimmed,
            isInMyDay: true,
            estimatedPomodoros: 1,
            sortOrder: nextOrder,
            list: defaultList
        )
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            modelContext.insert(item)
            try? modelContext.save()
        }
        newTaskTitle = ""
        BatongFeedback.lightTap(enabled: store.hapticsEnabled)
    }
}

// MARK: - Import Historical Tasks into My Day Sheet
private struct ImportToMyDaySheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TodoItem.createdAt, order: .reverse) private var allTasks: [TodoItem]

    private var candidates: [TodoItem] {
        allTasks.filter { !$0.isInMyDay && !$0.isCompleted }
    }

    var body: some View {
        NavigationStack {
            Group {
                if candidates.isEmpty {
                    ContentUnavailableView(
                        L10n.tr("myday.import.empty_title"),
                        systemImage: "sun.max",
                        description: Text(L10n.tr("myday.import.empty_desc"))
                    )
                } else {
                    List {
                        ForEach(candidates) { task in
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(task.listColor)
                                    .frame(width: 9, height: 9)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(task.title)
                                        .font(BatongTheme.font(size: 15, weight: .medium))
                                        .foregroundStyle(BatongTheme.inkPrimary)
                                    Text(L10n.tr("myday.import.meta", task.listName, task.estimatedPomodoros))
                                        .font(BatongTheme.font(size: 12))
                                        .foregroundStyle(BatongTheme.inkSecondary)
                                }

                                Spacer()

                                Button {
                                    withAnimation {
                                        task.isInMyDay = true
                                        try? modelContext.save()
                                    }
                                } label: {
                                    Text(L10n.tr("myday.import.btn"))
                                        .font(BatongTheme.font(size: 13, weight: .semibold))
                                        .foregroundStyle(BatongTheme.eyeBlue)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(BatongTheme.eyeBlue.opacity(0.12)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .background(BatongTheme.creamBackground.ignoresSafeArea())
            .navigationTitle(L10n.tr("myday.import.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.tr("common.done")) { dismiss() }
                        .foregroundStyle(BatongTheme.eyeBlue)
                }
            }
        }
    }
}
