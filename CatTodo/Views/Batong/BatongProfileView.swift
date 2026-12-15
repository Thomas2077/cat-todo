import SwiftUI
import SwiftData
import UserNotifications

struct BatongProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(PomodoroStore.self) private var store

    @Query(sort: \PomodoroRecord.endTime, order: .reverse) private var records: [PomodoroRecord]
    @Query private var allTasks: [TodoItem]

    @State private var quoteIndex: Int = 0
    @State private var showSettingsSheet = false
    @State private var showResetConfirm = false
    @State private var notificationStatusKey = "batong.setting.notif_check"

    private var companionQuotes: [String] {
        (0..<5).map { L10n.tr("batong.quote.\($0)") }
    }

    private var todayRecords: [PomodoroRecord] {
        records.filter { Calendar.current.isDateInToday($0.endTime) }
    }

    private var todayMinutes: Int {
        todayRecords.reduce(0) { $0 + $1.durationMinutes }
    }

    private var totalPomodoros: Int {
        records.count
    }

    private var completionPercentage: Int {
        guard !allTasks.isEmpty else { return 0 }
        let done = allTasks.filter { $0.isCompleted }.count
        return Int((Double(done) / Double(allTasks.count) * 100.0).rounded())
    }

    private struct DayStackSegment: Identifiable {
        let name: String
        let colorHex: String
        let minutes: Int
        var id: String { name }
    }

    private struct DayBarData: Identifiable {
        let id: Int
        let label: String
        let minutes: Int
        let isToday: Bool
        let segments: [DayStackSegment]
    }

    private var last7DaysData: [DayBarData] {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: .now)
        let weekdaySymbols = L10n.weekdayShortSymbols()

        return (0..<7).map { offset in
            let dayOffset = offset - 6
            let date = cal.date(byAdding: .day, value: dayOffset, to: todayStart) ?? todayStart
            let dayRecs = records.filter { cal.isDate($0.endTime, inSameDayAs: date) }
            let dayMinutes = dayRecs.reduce(0) { $0 + $1.durationMinutes }
            let grouped = Dictionary(grouping: dayRecs, by: \.listNameSnapshot)
            let segs = grouped.map { name, items in
                DayStackSegment(
                    name: name,
                    colorHex: items.first?.listColorHexSnapshot ?? "B7322B",
                    minutes: items.reduce(0) { $0 + $1.durationMinutes }
                )
            }.sorted { $0.minutes > $1.minutes }
            let wd = cal.component(.weekday, from: date) // 1 = Sun ... 7 = Sat
            let label = weekdaySymbols[(wd - 1) % 7]
            return DayBarData(id: offset, label: label, minutes: dayMinutes, isToday: offset == 6, segments: segs)
        }
    }

    private var listBreakdown: [(name: String, colorHex: String, minutes: Int)] {
        let grouped = Dictionary(grouping: records, by: \.listNameSnapshot)
        return grouped.map { key, items in
            let mins = items.reduce(0) { $0 + $1.durationMinutes }
            let hex = items.first?.listColorHexSnapshot ?? "B7322B"
            return (name: key, colorHex: hex, minutes: mins)
        }
        .sorted { $0.minutes > $1.minutes }
    }

    private var moodBadgeText: String {
        if store.isRunning {
            return store.phase == .focus ? L10n.tr("batong.mood.working") : L10n.tr("batong.mood.resting")
        }
        return todayRecords.isEmpty ? L10n.tr("batong.mood.waiting") : L10n.tr("batong.mood.purring")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(L10n.tr("batong.title"))
                        .font(BatongTheme.font(size: 26, weight: .bold))
                        .foregroundStyle(BatongTheme.inkPrimary)
                        .padding(.top, 8)

                    companionCard
                    metricsRow
                    weeklyTrendCard
                    if !listBreakdown.isEmpty {
                        listDistributionCard
                    }
                    settingsCard
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
            .background(BatongTheme.creamBackground.ignoresSafeArea())
            .navigationBarHidden(true)
            .sheet(isPresented: $showSettingsSheet) {
                PomodoroSettingsSheet()
            }
            .confirmationDialog(
                L10n.tr("batong.setting.reset_msg"),
                isPresented: $showResetConfirm,
                titleVisibility: .visible
            ) {
                Button(L10n.tr("batong.setting.reset_btn"), role: .destructive) {
                    SeedDataManager.resetToDemoData(context: modelContext)
                    store.activeTaskID = nil
                }
                Button(L10n.tr("common.cancel"), role: .cancel) {}
            }
            .onAppear {
                refreshNotificationStatus()
            }
        }
    }

    private var companionCard: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                quoteIndex = (quoteIndex + 1) % companionQuotes.count
            }
            BatongFeedback.lightTap(enabled: store.hapticsEnabled)
        } label: {
            HStack(spacing: 14) {
                Image("batong_avatar")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 68, height: 68)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(BatongTheme.creamBackground, lineWidth: 2.5))

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(L10n.tr("batong.name"))
                            .font(BatongTheme.font(size: 17, weight: .bold))
                            .foregroundStyle(BatongTheme.inkPrimary)

                        Text(moodBadgeText)
                            .font(BatongTheme.font(size: 11, weight: .semibold))
                            .foregroundStyle(BatongTheme.blanketRed)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(BatongTheme.blanketRed.opacity(0.12)))

                        Spacer()

                        Text(L10n.tr("batong.pet"))
                            .font(BatongTheme.font(size: 11.5, weight: .medium))
                            .foregroundStyle(BatongTheme.eyeBlue)
                    }

                    Text("“\(companionQuotes[quoteIndex])”")
                        .font(BatongTheme.font(size: 13))
                        .foregroundStyle(BatongTheme.inkSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(BatongTheme.cardWhite)
                    .shadow(color: .black.opacity(0.025), radius: 5, y: 2)
            )
        }
        .buttonStyle(.plain)
    }

    private var metricsRow: some View {
        HStack(spacing: 10) {
            metricBox(title: L10n.tr("batong.metric.today"), value: "\(todayMinutes)", unit: L10n.tr("batong.metric.today_unit"), accent: BatongTheme.blanketRed)
            metricBox(title: L10n.tr("batong.metric.total"), value: "\(totalPomodoros)", unit: L10n.tr("batong.metric.total_unit"), accent: BatongTheme.inkPrimary)
            metricBox(title: L10n.tr("batong.metric.done"), value: "\(completionPercentage)%", unit: L10n.tr("batong.metric.done_unit"), accent: BatongTheme.eyeBlue)
        }
    }

    private func metricBox(title: String, value: String, unit: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(BatongTheme.font(size: 12))
                .foregroundStyle(BatongTheme.inkSecondary)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(BatongTheme.numericFont(size: 22, weight: .bold))
                    .foregroundStyle(accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(unit)
                    .font(BatongTheme.font(size: 11))
                    .foregroundStyle(BatongTheme.inkSecondary)
                    .lineLimit(1)
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(BatongTheme.cardWhite)
                .shadow(color: .black.opacity(0.02), radius: 4, y: 2)
        )
    }

    private var weeklyTrendCard: some View {
        let weekTotal = last7DaysData.reduce(0) { $0 + $1.minutes }
        let maxVal = max(25, last7DaysData.map(\.minutes).max() ?? 25)

        return NavigationLink {
            TimeAnalyticsView()
        } label: {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.tr("batong.week_card.title"))
                            .font(BatongTheme.font(size: 15, weight: .semibold))
                            .foregroundStyle(BatongTheme.inkPrimary)
                        Text(L10n.tr("batong.week_card.total", L10n.formatDuration(weekTotal)))
                            .font(BatongTheme.font(size: 12))
                            .foregroundStyle(BatongTheme.inkSecondary)
                    }
                    Spacer()
                    HStack(spacing: 3) {
                        Text(L10n.tr("batong.week_card.more"))
                            .font(BatongTheme.font(size: 12.5, weight: .medium))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(BatongTheme.eyeBlue)
                }

                HStack(alignment: .bottom, spacing: 12) {
                    ForEach(last7DaysData) { day in
                        let barHeight = day.minutes == 0
                            ? 8.0
                            : max(14.0, (CGFloat(day.minutes) / CGFloat(maxVal)) * 96.0)
                        VStack(spacing: 6) {
                            if day.minutes > 0 {
                                Text("\(day.minutes)m")
                                    .font(BatongTheme.numericFont(size: 10, weight: .medium))
                                    .foregroundStyle(day.isToday ? BatongTheme.blanketRed : BatongTheme.inkSecondary)
                            }
                            if day.segments.isEmpty {
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(BatongTheme.warmSlot)
                                    .frame(width: 22, height: 8)
                            } else {
                                VStack(spacing: 1.5) {
                                    ForEach(day.segments) { seg in
                                        let segH = max(4.0, barHeight * (CGFloat(seg.minutes) / CGFloat(max(1, day.minutes))))
                                        Rectangle()
                                            .fill(Color(hex: seg.colorHex))
                                            .frame(width: 22, height: segH)
                                    }
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            }
                            Text(day.label)
                                .font(BatongTheme.font(size: 11.5, weight: day.isToday ? .semibold : .regular))
                                .foregroundStyle(day.isToday ? BatongTheme.blanketRed : BatongTheme.inkSecondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 132, alignment: .bottom)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(BatongTheme.cardWhite)
                    .shadow(color: .black.opacity(0.025), radius: 5, y: 2)
            )
        }
        .buttonStyle(.plain)
    }

    private var listDistributionCard: some View {
        let totalMins = max(1, listBreakdown.reduce(0) { $0 + $1.minutes })
        return VStack(alignment: .leading, spacing: 12) {
            Text(L10n.tr("batong.dist.title"))
                .font(BatongTheme.font(size: 15, weight: .semibold))
                .foregroundStyle(BatongTheme.inkPrimary)

            ForEach(listBreakdown, id: \.name) { entry in
                let ratio = CGFloat(entry.minutes) / CGFloat(totalMins)
                VStack(spacing: 5) {
                    HStack {
                        Circle()
                            .fill(Color(hex: entry.colorHex))
                            .frame(width: 8, height: 8)
                        Text(entry.name)
                            .font(BatongTheme.font(size: 13.5, weight: .medium))
                            .foregroundStyle(BatongTheme.inkPrimary)
                        Spacer()
                        Text(L10n.formatDuration(entry.minutes))
                            .font(BatongTheme.numericFont(size: 12.5, weight: .medium))
                            .foregroundStyle(BatongTheme.inkSecondary)
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(BatongTheme.warmSlot)
                            Capsule()
                                .fill(Color(hex: entry.colorHex))
                                .frame(width: max(8, geo.size.width * ratio))
                        }
                    }
                    .frame(height: 6)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(BatongTheme.cardWhite)
                .shadow(color: .black.opacity(0.025), radius: 5, y: 2)
        )
    }

    private var settingsCard: some View {
        @Bindable var bindableStore = store
        return VStack(spacing: 0) {
            Menu {
                ForEach(AppLanguage.allCases) { lang in
                    Button {
                        BatongFeedback.lightTap(enabled: store.hapticsEnabled)
                        store.appLanguage = lang
                    } label: {
                        if store.appLanguage == lang {
                            Label(lang.nativeName, systemImage: "checkmark")
                        } else {
                            Text(lang.nativeName)
                        }
                    }
                }
            } label: {
                settingsRow(
                    icon: "globe",
                    tint: BatongTheme.eyeBlue,
                    title: L10n.tr("lang.title"),
                    detail: store.appLanguage.nativeName
                )
            }
            .buttonStyle(.plain)

            Divider().overlay(BatongTheme.hairline).padding(.leading, 48)

            Button {
                showSettingsSheet = true
            } label: {
                settingsRow(
                    icon: "slider.horizontal.3",
                    tint: BatongTheme.blanketRed,
                    title: L10n.tr("batong.setting.timer"),
                    detail: L10n.tr("batong.setting.timer_val", store.focusMinutes, store.shortBreakMinutes, store.longBreakMinutes)
                )
            }
            .buttonStyle(.plain)

            Divider().overlay(BatongTheme.hairline).padding(.leading, 48)

            NavigationLink {
                PomodoroHistoryView()
            } label: {
                settingsRow(
                    icon: "clock.arrow.circlepath",
                    tint: BatongTheme.sageGreen,
                    title: L10n.tr("batong.setting.history"),
                    detail: L10n.tr("batong.setting.history_val", records.count)
                )
            }
            .buttonStyle(.plain)

            Divider().overlay(BatongTheme.hairline).padding(.leading, 48)

            Button {
                store.requestNotificationPermissionIfNeeded()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    refreshNotificationStatus()
                }
            } label: {
                settingsRow(
                    icon: "bell.badge",
                    tint: BatongTheme.eyeBlue,
                    title: L10n.tr("batong.setting.notif"),
                    detail: L10n.tr(notificationStatusKey)
                )
            }
            .buttonStyle(.plain)

            Divider().overlay(BatongTheme.hairline).padding(.leading, 48)

            Toggle(isOn: $bindableStore.hapticsEnabled) {
                HStack(spacing: 12) {
                    Image(systemName: "iphone.radiowaves.left.and.right")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(BatongTheme.catTaupe)
                        .frame(width: 24)
                    Text(L10n.tr("settings.haptics"))
                        .font(BatongTheme.font(size: 14.5, weight: .medium))
                        .foregroundStyle(BatongTheme.inkPrimary)
                }
            }
            .tint(BatongTheme.eyeBlue)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            Divider().overlay(BatongTheme.hairline).padding(.leading, 48)

            Button {
                showResetConfirm = true
            } label: {
                settingsRow(
                    icon: "arrow.triangle.2.circlepath",
                    tint: BatongTheme.inkSecondary,
                    title: L10n.tr("batong.setting.reset"),
                    detail: ""
                )
            }
            .buttonStyle(.plain)
        }
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(BatongTheme.cardWhite)
                .shadow(color: .black.opacity(0.025), radius: 5, y: 2)
        )
    }

    private func settingsRow(icon: String, tint: Color, title: String, detail: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 24)

            Text(title)
                .font(BatongTheme.font(size: 14.5, weight: .medium))
                .foregroundStyle(BatongTheme.inkPrimary)

            Spacer()

            if !detail.isEmpty {
                Text(detail)
                    .font(BatongTheme.font(size: 13))
                    .foregroundStyle(BatongTheme.inkSecondary)
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(BatongTheme.inkMuted)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13.5)
        .contentShape(Rectangle())
    }

    private func refreshNotificationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                switch settings.authorizationStatus {
                case .authorized, .provisional, .ephemeral:
                    notificationStatusKey = "batong.setting.notif_on"
                case .denied:
                    notificationStatusKey = "batong.setting.notif_off"
                case .notDetermined:
                    notificationStatusKey = "batong.setting.notif_ask"
                @unknown default:
                    notificationStatusKey = "batong.setting.notif_check"
                }
            }
        }
    }
}
