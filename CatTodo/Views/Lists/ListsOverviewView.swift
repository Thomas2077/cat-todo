import SwiftUI
import SwiftData

enum SmartListCategory: String, Identifiable {
    case myDay
    case important
    case planned
    case all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .myDay: return L10n.tr("lists.smart.myday")
        case .important: return L10n.tr("lists.smart.important")
        case .planned: return L10n.tr("lists.smart.planned")
        case .all: return L10n.tr("lists.smart.all")
        }
    }
}

struct ListsOverviewView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(PomodoroStore.self) private var store

    @Query(sort: \TaskList.sortOrder) private var customLists: [TaskList]
    @Query(sort: \TodoItem.sortOrder) private var allTasks: [TodoItem]
    @Query(sort: \PomodoroRecord.endTime, order: .reverse) private var allRecords: [PomodoroRecord]

    @State private var searchText: String = ""
    @State private var showCreateListSheet = false
    @State private var editingList: TaskList?
    @State private var editingTask: TodoItem?

    private var myDayCount: Int { allTasks.filter { $0.isInMyDay }.count }
    private var remainingMyDayCount: Int { allTasks.filter { $0.isInMyDay && !$0.isCompleted }.count }
    private var importantCount: Int { allTasks.filter { $0.isImportant }.count }
    private var plannedCount: Int { allTasks.filter { $0.dueDate != nil }.count }
    private var todayRecords: [PomodoroRecord] {
        allRecords.filter { Calendar.current.isDateInToday($0.endTime) }
    }
    private var todayFocusMinutes: Int {
        todayRecords.reduce(0) { $0 + $1.durationMinutes }
    }

    private var searchResults: [TodoItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        return allTasks.filter {
            $0.title.localizedCaseInsensitiveContains(query) ||
            $0.notes.localizedCaseInsensitiveContains(query) ||
            $0.listName.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    headerProfile
                    searchBar

                    if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        searchResultsSection
                    } else {
                        smartListsCard
                        customListsSection
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 14)
                .padding(.bottom, 26)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(BatongTheme.creamBackground.ignoresSafeArea())
            .navigationBarHidden(true)
            .sheet(isPresented: $showCreateListSheet) {
                EditListSheet(existingList: nil)
            }
            .sheet(item: $editingList) { list in
                EditListSheet(existingList: list)
            }
            .sheet(item: $editingTask) { task in
                TaskDetailSheet(item: task)
            }
        }
    }

    private var headerProfile: some View {
        HStack(spacing: 12) {
            Image("batong_avatar")
                .resizable()
                .scaledToFill()
                .frame(width: 44, height: 44)
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.white, lineWidth: 2))

            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.tr("lists.header_title"))
                    .font(BatongTheme.font(size: 18, weight: .bold))
                    .foregroundStyle(BatongTheme.inkPrimary)

                Text(L10n.tr("lists.header_sub", remainingMyDayCount, todayFocusMinutes))
                    .font(BatongTheme.font(size: 12.5))
                    .foregroundStyle(BatongTheme.inkSecondary)
            }

            Spacer()
        }
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(BatongTheme.inkSecondary)

            TextField(L10n.tr("lists.search"), text: $searchText)
                .font(BatongTheme.font(size: 14.5))
                .foregroundStyle(BatongTheme.inkPrimary)

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(BatongTheme.inkMuted)
                }
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(BatongTheme.warmSlot)
        )
    }

    private var searchResultsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.tr("lists.search_results", searchResults.count))
                .font(BatongTheme.font(size: 13, weight: .semibold))
                .foregroundStyle(BatongTheme.inkSecondary)

            if searchResults.isEmpty {
                Text(L10n.tr("lists.search_empty", searchText))
                    .font(BatongTheme.font(size: 14))
                    .foregroundStyle(BatongTheme.inkSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(searchResults) { item in
                        TaskRowCard(item: item) {
                            editingTask = item
                        }
                    }
                }
            }
        }
    }

    private var smartListsCard: some View {
        VStack(spacing: 0) {
            Button {
                store.selectedTab = .today
            } label: {
                smartRowLabel(icon: "sun.max", tint: BatongTheme.eyeBlue, title: L10n.tr("lists.smart.myday"), count: myDayCount)
            }
            .buttonStyle(.plain)

            rowDivider

            NavigationLink {
                SmartListDetailView(category: .important)
            } label: {
                smartRowLabel(icon: "star", tint: BatongTheme.blanketRed, title: L10n.tr("lists.smart.important"), count: importantCount)
            }
            .buttonStyle(.plain)

            rowDivider

            NavigationLink {
                SmartListDetailView(category: .planned)
            } label: {
                smartRowLabel(icon: "calendar", tint: BatongTheme.sageGreen, title: L10n.tr("lists.smart.planned"), count: plannedCount)
            }
            .buttonStyle(.plain)

            rowDivider

            NavigationLink {
                PomodoroHistoryView()
            } label: {
                smartRowLabel(icon: "timer", tint: BatongTheme.blanketRed, title: L10n.tr("lists.smart.history"), count: todayRecords.count)
            }
            .buttonStyle(.plain)

            rowDivider

            NavigationLink {
                SmartListDetailView(category: .all)
            } label: {
                smartRowLabel(icon: "list.bullet", tint: BatongTheme.inkSecondary, title: L10n.tr("lists.smart.all"), count: allTasks.count)
            }
            .buttonStyle(.plain)
        }
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(BatongTheme.cardWhite)
                .shadow(color: .black.opacity(0.025), radius: 5, y: 2)
        )
    }

    private var customListsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.tr("lists.my_lists"))
                .font(BatongTheme.font(size: 13, weight: .semibold))
                .foregroundStyle(BatongTheme.inkSecondary)
                .padding(.leading, 4)

            VStack(spacing: 0) {
                ForEach(Array(customLists.enumerated()), id: \.element.id) { index, list in
                    NavigationLink {
                        CustomListDetailView(list: list)
                    } label: {
                        HStack(spacing: 12) {
                            Circle()
                                .fill(list.color)
                                .frame(width: 10, height: 10)

                            Text(list.name)
                                .font(BatongTheme.font(size: 15, weight: .medium))
                                .foregroundStyle(BatongTheme.inkPrimary)

                            Spacer()

                            Text("\(list.items.count)")
                                .font(BatongTheme.numericFont(size: 14, weight: .medium))
                                .foregroundStyle(BatongTheme.inkSecondary)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13.5)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button {
                            editingList = list
                        } label: {
                            Label(L10n.tr("lists.edit_list_ctx"), systemImage: "pencil")
                        }

                        if customLists.count > 1 {
                            Button(role: .destructive) {
                                modelContext.delete(list)
                                try? modelContext.save()
                            } label: {
                                Label(L10n.tr("lists.delete_list"), systemImage: "trash")
                            }
                        }
                    }

                    if index < customLists.count - 1 {
                        Divider()
                            .overlay(BatongTheme.hairline)
                            .padding(.leading, 38)
                    }
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(BatongTheme.cardWhite)
                    .shadow(color: .black.opacity(0.025), radius: 5, y: 2)
            )

            Button {
                showCreateListSheet = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                    Text(L10n.tr("lists.new_list"))
                        .font(BatongTheme.font(size: 15, weight: .semibold))
                }
                .foregroundStyle(BatongTheme.eyeBlue)
                .padding(.horizontal, 6)
                .padding(.vertical, 8)
            }
        }
    }

    private func smartRowLabel(icon: String, tint: Color, title: String, count: Int) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(tint.opacity(0.12))
                .frame(width: 30, height: 30)
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(tint)
                )

            Text(title)
                .font(BatongTheme.font(size: 15, weight: .medium))
                .foregroundStyle(BatongTheme.inkPrimary)

            Spacer()

            Text("\(count)")
                .font(BatongTheme.numericFont(size: 14, weight: .medium))
                .foregroundStyle(BatongTheme.inkSecondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    private var rowDivider: some View {
        Divider()
            .overlay(BatongTheme.hairline)
            .padding(.leading, 56)
    }
}

// MARK: - Smart List Detail View
struct SmartListDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(PomodoroStore.self) private var store
    @Query(sort: \TodoItem.sortOrder) private var allTasks: [TodoItem]
    @Query(sort: \TaskList.sortOrder) private var lists: [TaskList]

    let category: SmartListCategory
    @State private var newTitle = ""
    @State private var editingTask: TodoItem?

    private var filteredTasks: [TodoItem] {
        switch category {
        case .myDay:
            return allTasks.filter { $0.isInMyDay }
        case .important:
            return allTasks.filter { $0.isImportant }
        case .planned:
            return allTasks
                .filter { $0.dueDate != nil }
                .sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }
        case .all:
            return allTasks
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: "plus")
                        .foregroundStyle(BatongTheme.eyeBlue)
                    TextField(L10n.tr("lists.add_to_smart", category.title), text: $newTitle)
                        .font(BatongTheme.font(size: 15))
                        .submitLabel(.done)
                        .onSubmit(addQuickTask)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 14).fill(BatongTheme.cardWhite))

                if filteredTasks.isEmpty {
                    ContentUnavailableView(
                        L10n.tr("lists.empty_title"),
                        systemImage: "tray",
                        description: Text(L10n.tr("lists.empty_desc"))
                    )
                    .padding(.top, 36)
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(filteredTasks) { item in
                            TaskRowCard(item: item) {
                                editingTask = item
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(BatongTheme.creamBackground.ignoresSafeArea())
        .navigationTitle(category.title)
        .navigationBarTitleDisplayMode(.large)
        .sheet(item: $editingTask) { task in
            TaskDetailSheet(item: task)
        }
    }

    private func addQuickTask() {
        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let nextOrder = (allTasks.map(\.sortOrder).max() ?? 0) + 1
        let item = TodoItem(
            title: trimmed,
            isInMyDay: category == .myDay,
            isImportant: category == .important,
            dueDate: category == .planned ? .now : nil,
            sortOrder: nextOrder,
            list: lists.first
        )
        modelContext.insert(item)
        try? modelContext.save()
        newTitle = ""
        BatongFeedback.lightTap(enabled: store.hapticsEnabled)
    }
}

// MARK: - Custom List Detail View
struct CustomListDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(PomodoroStore.self) private var store
    @Query(sort: \TodoItem.sortOrder) private var allTasks: [TodoItem]

    @Bindable var list: TaskList
    @State private var newTitle = ""
    @State private var editingTask: TodoItem?
    @State private var showEditList = false

    private var listTasks: [TodoItem] {
        allTasks.filter { $0.list?.id == list.id }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    Circle().fill(list.color).frame(width: 9, height: 9)
                    TextField(L10n.tr("lists.add_to_custom", list.name), text: $newTitle)
                        .font(BatongTheme.font(size: 15))
                        .submitLabel(.done)
                        .onSubmit(addTask)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 14).fill(BatongTheme.cardWhite))

                if listTasks.isEmpty {
                    ContentUnavailableView(
                        L10n.tr("lists.custom_empty_title"),
                        systemImage: "checklist",
                        description: Text(L10n.tr("lists.custom_empty_desc", list.name))
                    )
                    .padding(.top, 36)
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(listTasks) { item in
                            TaskRowCard(item: item) {
                                editingTask = item
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(BatongTheme.creamBackground.ignoresSafeArea())
        .navigationTitle(list.name)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(L10n.tr("lists.edit_list")) {
                    showEditList = true
                }
                .foregroundStyle(BatongTheme.eyeBlue)
            }
        }
        .sheet(item: $editingTask) { task in
            TaskDetailSheet(item: task)
        }
        .sheet(isPresented: $showEditList) {
            EditListSheet(existingList: list)
        }
    }

    private func addTask() {
        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let nextOrder = (allTasks.map(\.sortOrder).max() ?? 0) + 1
        let item = TodoItem(title: trimmed, sortOrder: nextOrder, list: list)
        modelContext.insert(item)
        try? modelContext.save()
        newTitle = ""
        BatongFeedback.lightTap(enabled: store.hapticsEnabled)
    }
}

// MARK: - Create / Edit Custom List Sheet
struct EditListSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TaskList.sortOrder) private var existingLists: [TaskList]

    let existingList: TaskList?

    @State private var name: String = ""
    @State private var selectedHex: String = "3B6D9E"

    var body: some View {
        NavigationStack {
            Form {
                Section(L10n.tr("lists.form.name")) {
                    TextField(L10n.tr("lists.form.placeholder"), text: $name)
                }

                Section(L10n.tr("lists.form.color")) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 14) {
                        ForEach(BatongTheme.listPalette) { option in
                            let isSelected = selectedHex.uppercased() == option.hex.uppercased()
                            Button {
                                selectedHex = option.hex
                            } label: {
                                HStack(spacing: 8) {
                                    Circle()
                                        .fill(option.color)
                                        .frame(width: 14, height: 14)
                                    Text(option.name)
                                        .font(BatongTheme.font(size: 13.5, weight: isSelected ? .semibold : .regular))
                                        .foregroundStyle(BatongTheme.inkPrimary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(isSelected ? option.color.opacity(0.14) : BatongTheme.creamBackground)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(isSelected ? option.color : .clear, lineWidth: 1.5)
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
            .scrollContentBackground(.hidden)
            .background(BatongTheme.creamBackground)
            .navigationTitle(existingList == nil ? L10n.tr("lists.new_list") : L10n.tr("lists.edit_list"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.cancel")) { dismiss() }
                        .foregroundStyle(BatongTheme.inkSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.tr("common.save")) {
                        saveList()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(BatongTheme.eyeBlue)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let list = existingList {
                    name = list.name
                    selectedHex = list.colorHex
                }
            }
        }
    }

    private func saveList() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        if let list = existingList {
            list.name = trimmed
            list.colorHex = selectedHex
        } else {
            let nextOrder = (existingLists.map(\.sortOrder).max() ?? 0) + 1
            let created = TaskList(name: trimmed, colorHex: selectedHex, sortOrder: nextOrder)
            modelContext.insert(created)
        }
        try? modelContext.save()
    }
}
