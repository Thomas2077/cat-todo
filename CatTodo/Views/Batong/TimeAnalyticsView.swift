import SwiftUI
import SwiftData

enum AnalyticsTimeRange: String, CaseIterable, Identifiable {
    case day
    case week
    case month
    case all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .day: return L10n.tr("analytics.range.day")
        case .week: return L10n.tr("analytics.range.week")
        case .month: return L10n.tr("analytics.range.month")
        case .all: return L10n.tr("analytics.range.all")
        }
    }

    var subtitle: String {
        switch self {
        case .day: return L10n.tr("analytics.sub.day")
        case .week: return L10n.tr("analytics.sub.week")
        case .month: return L10n.tr("analytics.sub.month")
        case .all: return L10n.tr("analytics.sub.all")
        }
    }
}

enum AnalyticsBreakdownMode: String, CaseIterable, Identifiable {
    case byCategory
    case byTask

    var id: String { rawValue }

    var title: String {
        switch self {
        case .byCategory: return L10n.tr("analytics.mode.category")
        case .byTask: return L10n.tr("analytics.mode.task")
        }
    }
}

struct TimeAnalyticsView: View {
    @Query(sort: \PomodoroRecord.endTime, order: .reverse) private var allRecords: [PomodoroRecord]

    @State private var selectedRange: AnalyticsTimeRange = .week
    @State private var breakdownMode: AnalyticsBreakdownMode = .byCategory
    @State private var selectedCategoryFilter: String? = nil

    // MARK: - Filtered Records by Range
    private var rangeRecords: [PomodoroRecord] {
        let cal = Calendar.current
        let now = Date.now
        switch selectedRange {
        case .day:
            return allRecords.filter { cal.isDateInToday($0.endTime) }
        case .week:
            guard let start = cal.date(byAdding: .day, value: -6, to: cal.startOfDay(for: now)) else {
                return allRecords
            }
            return allRecords.filter { $0.endTime >= start }
        case .month:
            guard let start = cal.date(byAdding: .day, value: -29, to: cal.startOfDay(for: now)) else {
                return allRecords
            }
            return allRecords.filter { $0.endTime >= start }
        case .all:
            return allRecords
        }
    }

    private var displayedRecords: [PomodoroRecord] {
        if let filter = selectedCategoryFilter {
            return rangeRecords.filter { $0.listNameSnapshot == filter }
        }
        return rangeRecords
    }

    private var totalMinutes: Int {
        displayedRecords.reduce(0) { $0 + $1.durationMinutes }
    }

    private var averageDailyMinutes: Int {
        switch selectedRange {
        case .day:
            return totalMinutes
        case .week:
            return totalMinutes / 7
        case .month:
            return totalMinutes / 30
        case .all:
            let days = Set(displayedRecords.map { Calendar.current.startOfDay(for: $0.endTime) }).count
            return days > 0 ? totalMinutes / days : 0
        }
    }

    // MARK: - Category Legend & Summary
    struct CategorySummary: Identifiable {
        let name: String
        let colorHex: String
        let minutes: Int
        let count: Int
        var id: String { name }
    }

    private var categorySummaries: [CategorySummary] {
        let grouped = Dictionary(grouping: rangeRecords, by: \.listNameSnapshot)
        return grouped.map { name, items in
            CategorySummary(
                name: name,
                colorHex: items.first?.listColorHexSnapshot ?? "B7322B",
                minutes: items.reduce(0) { $0 + $1.durationMinutes },
                count: items.count
            )
        }
        .sorted { $0.minutes > $1.minutes }
    }

    // MARK: - Task Summary
    struct TaskTimeSummary: Identifiable {
        let title: String
        let listName: String
        let colorHex: String
        let minutes: Int
        let count: Int
        var id: String { "\(listName)__\(title)" }
    }

    private var taskSummaries: [TaskTimeSummary] {
        let grouped = Dictionary(grouping: displayedRecords) { "\($0.listNameSnapshot)__\($0.taskTitleSnapshot)" }
        return grouped.values.compactMap { items in
            guard let first = items.first else { return nil }
            return TaskTimeSummary(
                title: first.taskTitleSnapshot,
                listName: first.listNameSnapshot,
                colorHex: first.listColorHexSnapshot,
                minutes: items.reduce(0) { $0 + $1.durationMinutes },
                count: items.count
            )
        }
        .sorted { $0.minutes > $1.minutes }
    }

    // MARK: - Stacked Chart Buckets
    struct StackSegment: Identifiable {
        let category: String
        let colorHex: String
        let minutes: Int
        var id: String { category }
    }

    struct TimeBucket: Identifiable {
        let id: String
        let label: String
        let isHighlighted: Bool
        let segments: [StackSegment]

        var totalMinutes: Int {
            segments.reduce(0) { $0 + $1.minutes }
        }
    }

    private var chartBuckets: [TimeBucket] {
        let cal = Calendar.current
        let now = Date.now
        let todayStart = cal.startOfDay(for: now)

        switch selectedRange {
        case .day:
            let slots: [(String, ClosedRange<Int>)] = [
                (L10n.tr("analytics.slot.night"), 0...5),
                (L10n.tr("analytics.slot.morning"), 6...11),
                (L10n.tr("analytics.slot.afternoon"), 12...17),
                (L10n.tr("analytics.slot.evening"), 18...23)
            ]
            let currentHour = cal.component(.hour, from: now)
            return slots.map { name, range in
                let bucketItems = displayedRecords.filter { range.contains(cal.component(.hour, from: $0.endTime)) }
                return TimeBucket(
                    id: name,
                    label: name,
                    isHighlighted: range.contains(currentHour),
                    segments: makeSegments(from: bucketItems)
                )
            }

        case .week:
            let weekdaySymbols = L10n.weekdayShortSymbols()
            return (0..<7).map { offset in
                let date = cal.date(byAdding: .day, value: offset - 6, to: todayStart) ?? todayStart
                let wd = cal.component(.weekday, from: date)
                let label = offset == 6 ? L10n.tr("analytics.label.today") : L10n.weekdayPrefix(weekdaySymbols[(wd - 1) % 7])
                let bucketItems = displayedRecords.filter { cal.isDate($0.endTime, inSameDayAs: date) }
                return TimeBucket(
                    id: "w_\(offset)",
                    label: label,
                    isHighlighted: offset == 6,
                    segments: makeSegments(from: bucketItems)
                )
            }

        case .month:
            return (0..<5).map { idx in
                let daysAgoStart = (4 - idx) * 6 + 5
                let daysAgoEnd = (4 - idx) * 6
                let start = cal.date(byAdding: .day, value: -daysAgoStart, to: todayStart) ?? todayStart
                let end = cal.date(byAdding: .day, value: -daysAgoEnd + 1, to: todayStart) ?? now
                let bucketItems = displayedRecords.filter { $0.endTime >= start && $0.endTime < end }
                let label = idx == 4 ? L10n.tr("analytics.label.last6d") : "\(formatShortMonthDay(start))"
                return TimeBucket(
                    id: "m_\(idx)",
                    label: label,
                    isHighlighted: idx == 4,
                    segments: makeSegments(from: bucketItems)
                )
            }

        case .all:
            return (0..<6).map { idx in
                let offset = idx - 5
                let monthDate = cal.date(byAdding: .month, value: offset, to: now) ?? now
                let targetComps = cal.dateComponents([.year, .month], from: monthDate)
                let bucketItems = displayedRecords.filter {
                    let c = cal.dateComponents([.year, .month], from: $0.endTime)
                    return c.year == targetComps.year && c.month == targetComps.month
                }
                let monthNum = targetComps.month ?? 1
                return TimeBucket(
                    id: "all_\(idx)",
                    label: L10n.tr("analytics.label.month", monthNum),
                    isHighlighted: idx == 5,
                    segments: makeSegments(from: bucketItems)
                )
            }
        }
    }

    private func makeSegments(from items: [PomodoroRecord]) -> [StackSegment] {
        let grouped = Dictionary(grouping: items, by: \.listNameSnapshot)
        return grouped.map { name, recs in
            StackSegment(
                category: name,
                colorHex: recs.first?.listColorHexSnapshot ?? "B7322B",
                minutes: recs.reduce(0) { $0 + $1.durationMinutes }
            )
        }
        .sorted { $0.minutes > $1.minutes }
    }

    // MARK: - Body
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                timeRangePicker
                summaryAndStackedChartCard
                breakdownCard
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(BatongTheme.creamBackground.ignoresSafeArea())
        .navigationTitle(L10n.tr("analytics.title"))
        .navigationBarTitleDisplayMode(.large)
    }

    // MARK: - Time Range Picker
    private var timeRangePicker: some View {
        HStack(spacing: 4) {
            ForEach(AnalyticsTimeRange.allCases) { range in
                let isSelected = selectedRange == range
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        selectedRange = range
                    }
                } label: {
                    Text(range.title)
                        .font(BatongTheme.font(size: 13.5, weight: isSelected ? .semibold : .regular))
                        .foregroundStyle(isSelected ? BatongTheme.inkPrimary : BatongTheme.inkSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(isSelected ? BatongTheme.cardWhite : Color.clear)
                                .shadow(color: isSelected ? .black.opacity(0.05) : .clear, radius: 3, y: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(BatongTheme.warmSlot))
    }

    // MARK: - Screen-Time Style Summary & Stacked Bar Chart
    private var summaryAndStackedChartCard: some View {
        let maxBucketMinutes = max(25, chartBuckets.map(\.totalMinutes).max() ?? 25)

        return VStack(alignment: .leading, spacing: 16) {
            // Big Screen Time Headline
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(selectedRange.subtitle)
                            .font(BatongTheme.font(size: 12.5))
                            .foregroundStyle(BatongTheme.inkSecondary)

                        if let activeFilter = selectedCategoryFilter {
                            Button {
                                withAnimation { selectedCategoryFilter = nil }
                            } label: {
                                HStack(spacing: 3) {
                                    Text(L10n.tr("analytics.filtered", activeFilter))
                                    Image(systemName: "xmark")
                                        .font(.system(size: 9, weight: .bold))
                                }
                                .font(BatongTheme.font(size: 11, weight: .semibold))
                                .foregroundStyle(BatongTheme.eyeBlue)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(BatongTheme.eyeBlue.opacity(0.12)))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Text(L10n.formatDuration(totalMinutes))
                        .font(BatongTheme.numericFont(size: 32, weight: .bold))
                        .foregroundStyle(BatongTheme.inkPrimary)

                    Text(L10n.tr("analytics.avg_summary", displayedRecords.count, L10n.formatDuration(averageDailyMinutes)))
                        .font(BatongTheme.font(size: 12.5))
                        .foregroundStyle(BatongTheme.inkSecondary)
                }

                Spacer()
            }

            // Stacked Bar Chart with reference grid lines
            ZStack(alignment: .bottom) {
                // Horizontal dashed guide lines (top & mid)
                VStack {
                    HStack {
                        Rectangle()
                            .fill(BatongTheme.hairline)
                            .frame(height: 1)
                        Text(Self.shortAxisLabel(maxBucketMinutes))
                            .font(BatongTheme.numericFont(size: 10, weight: .regular))
                            .foregroundStyle(BatongTheme.inkMuted)
                            .frame(width: 34, alignment: .trailing)
                    }
                    Spacer()
                    HStack {
                        Rectangle()
                            .fill(BatongTheme.hairline)
                            .frame(height: 1)
                        Text(Self.shortAxisLabel(maxBucketMinutes / 2))
                            .font(BatongTheme.numericFont(size: 10, weight: .regular))
                            .foregroundStyle(BatongTheme.inkMuted)
                            .frame(width: 34, alignment: .trailing)
                    }
                    Spacer()
                    Rectangle()
                        .fill(BatongTheme.hairline)
                        .frame(height: 1)
                        .padding(.trailing, 38)
                }
                .frame(height: 140)
                .padding(.bottom, 22)

                // Stacked Columns
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(chartBuckets) { bucket in
                        VStack(spacing: 6) {
                            if bucket.totalMinutes > 0 {
                                Text("\(bucket.totalMinutes)m")
                                    .font(BatongTheme.numericFont(size: 9.5, weight: .medium))
                                    .foregroundStyle(bucket.isHighlighted ? BatongTheme.blanketRed : BatongTheme.inkSecondary)
                                    .lineLimit(1)
                            }

                            stackedColumn(bucket: bucket, maxMinutes: maxBucketMinutes, maxHeight: 126)

                            Text(bucket.label)
                                .font(BatongTheme.font(size: 11, weight: bucket.isHighlighted ? .semibold : .regular))
                                .foregroundStyle(bucket.isHighlighted ? BatongTheme.blanketRed : BatongTheme.inkSecondary)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.trailing, 36)
            }
            .frame(height: 176)

            // Interactive Category Legend
            if !categorySummaries.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(categorySummaries) { cat in
                            let isActive = selectedCategoryFilter == cat.name
                            Button {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                    selectedCategoryFilter = isActive ? nil : cat.name
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Circle()
                                        .fill(Color(hex: cat.colorHex))
                                        .frame(width: 8, height: 8)
                                    Text(cat.name)
                                        .font(BatongTheme.font(size: 12, weight: isActive ? .semibold : .medium))
                                        .foregroundStyle(BatongTheme.inkPrimary)
                                    Text(Self.formatDurationCompact(cat.minutes))
                                        .font(BatongTheme.numericFont(size: 11, weight: .regular))
                                        .foregroundStyle(BatongTheme.inkSecondary)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(isActive ? Color(hex: cat.colorHex).opacity(0.16) : BatongTheme.creamBackground)
                                        .overlay(
                                            Capsule().stroke(isActive ? Color(hex: cat.colorHex) : .clear, lineWidth: 1.2)
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(BatongTheme.cardWhite)
                .shadow(color: .black.opacity(0.025), radius: 5, y: 2)
        )
    }

    private func stackedColumn(bucket: TimeBucket, maxMinutes: Int, maxHeight: CGFloat) -> some View {
        let totalHeight = bucket.totalMinutes == 0
            ? 6.0
            : max(12.0, (CGFloat(bucket.totalMinutes) / CGFloat(maxMinutes)) * maxHeight)

        return Group {
            if bucket.segments.isEmpty {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(BatongTheme.warmSlot)
                    .frame(width: 24, height: 6)
            } else {
                VStack(spacing: 1.5) {
                    ForEach(bucket.segments) { seg in
                        let segRatio = CGFloat(seg.minutes) / CGFloat(max(1, bucket.totalMinutes))
                        let segH = max(4.0, totalHeight * segRatio)
                        Rectangle()
                            .fill(Color(hex: seg.colorHex))
                            .frame(width: 24, height: segH)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            }
        }
    }

    // MARK: - Breakdown Ranking Card (By Category / By Task)
    private var breakdownCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(L10n.tr("analytics.detail_title"))
                    .font(BatongTheme.font(size: 16, weight: .bold))
                    .foregroundStyle(BatongTheme.inkPrimary)

                Spacer()

                HStack(spacing: 3) {
                    ForEach(AnalyticsBreakdownMode.allCases) { mode in
                        let isSelected = breakdownMode == mode
                        Button {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                breakdownMode = mode
                            }
                        } label: {
                            Text(mode.title)
                                .font(BatongTheme.font(size: 12, weight: isSelected ? .semibold : .regular))
                                .foregroundStyle(isSelected ? BatongTheme.inkPrimary : BatongTheme.inkSecondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(isSelected ? BatongTheme.cardWhite : Color.clear)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(3)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(BatongTheme.warmSlot))
            }

            if breakdownMode == .byCategory {
                if categorySummaries.isEmpty {
                    emptyHint
                } else {
                    let denom = max(1, rangeRecords.reduce(0) { $0 + $1.durationMinutes })
                    VStack(spacing: 14) {
                        ForEach(categorySummaries) { cat in
                            let ratio = CGFloat(cat.minutes) / CGFloat(denom)
                            let pct = Int((Double(cat.minutes) / Double(denom) * 100).rounded())
                            let isFiltered = selectedCategoryFilter == cat.name

                            Button {
                                withAnimation {
                                    selectedCategoryFilter = isFiltered ? nil : cat.name
                                    breakdownMode = .byTask
                                }
                            } label: {
                                VStack(spacing: 6) {
                                    HStack {
                                        Circle()
                                            .fill(Color(hex: cat.colorHex))
                                            .frame(width: 10, height: 10)

                                        Text(cat.name)
                                            .font(BatongTheme.font(size: 14.5, weight: .semibold))
                                            .foregroundStyle(BatongTheme.inkPrimary)

                                        Text(L10n.tr("analytics.pomo_count", cat.count))
                                            .font(BatongTheme.font(size: 12))
                                            .foregroundStyle(BatongTheme.inkSecondary)

                                        Spacer()

                                        Text(L10n.formatDuration(cat.minutes))
                                            .font(BatongTheme.numericFont(size: 14, weight: .semibold))
                                            .foregroundStyle(BatongTheme.inkPrimary)

                                        Text("\(pct)%")
                                            .font(BatongTheme.numericFont(size: 12, weight: .medium))
                                            .foregroundStyle(BatongTheme.inkSecondary)
                                            .frame(width: 34, alignment: .trailing)
                                    }

                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            Capsule().fill(BatongTheme.warmSlot)
                                            Capsule()
                                                .fill(Color(hex: cat.colorHex))
                                                .frame(width: max(8, geo.size.width * ratio))
                                        }
                                    }
                                    .frame(height: 7)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            } else {
                if taskSummaries.isEmpty {
                    emptyHint
                } else {
                    let maxTaskMins = max(1, taskSummaries.first?.minutes ?? 1)
                    let totalDenom = max(1, totalMinutes)
                    VStack(spacing: 14) {
                        ForEach(taskSummaries) { item in
                            let barRatio = CGFloat(item.minutes) / CGFloat(maxTaskMins)
                            let pct = Int((Double(item.minutes) / Double(totalDenom) * 100).rounded())
                            VStack(spacing: 6) {
                                HStack(alignment: .firstTextBaseline) {
                                    Circle()
                                        .fill(Color(hex: item.colorHex))
                                        .frame(width: 8, height: 8)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.title)
                                            .font(BatongTheme.font(size: 14.5, weight: .medium))
                                            .foregroundStyle(BatongTheme.inkPrimary)
                                            .lineLimit(1)
                                        Text(L10n.tr("analytics.task_meta", item.listName, item.count, pct))
                                            .font(BatongTheme.font(size: 11.5))
                                            .foregroundStyle(BatongTheme.inkSecondary)
                                    }

                                    Spacer()

                                    Text(L10n.formatDuration(item.minutes))
                                        .font(BatongTheme.numericFont(size: 13.5, weight: .semibold))
                                        .foregroundStyle(BatongTheme.blanketRed)
                                }

                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(BatongTheme.warmSlot)
                                        Capsule()
                                            .fill(Color(hex: item.colorHex))
                                            .frame(width: max(8, geo.size.width * barRatio))
                                    }
                                }
                                .frame(height: 6)
                            }
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(BatongTheme.cardWhite)
                .shadow(color: .black.opacity(0.025), radius: 5, y: 2)
        )
    }

    private var emptyHint: some View {
        Text(L10n.tr("analytics.empty"))
            .font(BatongTheme.font(size: 13.5))
            .foregroundStyle(BatongTheme.inkSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
    }

    // MARK: - Formatters
    static func formatDurationChinese(_ minutes: Int) -> String {
        if minutes < 60 {
            return "\(minutes) 分钟"
        }
        let h = minutes / 60
        let m = minutes % 60
        return m == 0 ? "\(h) 小时" : "\(h) 小时 \(m) 分钟"
    }

    static func formatDurationCompact(_ minutes: Int) -> String {
        if minutes < 60 { return "\(minutes)m" }
        let h = minutes / 60
        let m = minutes % 60
        return m == 0 ? "\(h)h" : "\(h)h\(m)m"
    }

    private static func shortAxisLabel(_ minutes: Int) -> String {
        if minutes >= 60 {
            let hours = Double(minutes) / 60.0
            return String(format: "%.1fh", hours)
        }
        return "\(minutes)m"
    }

    private func formatShortMonthDay(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "M/d"
        return formatter.string(from: date)
    }
}
