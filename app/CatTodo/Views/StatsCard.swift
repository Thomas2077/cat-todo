import SwiftUI

struct StatsCard: View {
    @Environment(TodoStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("📊 今日专注")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.ink)

            HStack(spacing: 10) {
                StatTile(caption: "分钟") {
                    Text("\(store.todayMinutes)")
                }
                StatTile(caption: "番茄（小鱼干）") {
                    Text(fishText)
                }
                StatTile(caption: "已完成任务") {
                    Text("\(store.todayDoneCount)")
                }
            }

            WeekBars(bars: store.weekBars)
                .frame(height: 130)
        }
        .card()
    }

    private var fishText: String {
        let count = store.todayPomodoros
        switch count {
        case 0: return "0"
        case 1...3: return String(repeating: "🐟", count: count)
        default: return "🐟×\(count)"
        }
    }
}

private struct StatTile<Value: View>: View {
    let caption: String
    @ViewBuilder var value: Value

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            value
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(caption)
                .font(.caption)
                .foregroundStyle(Palette.subInk)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Palette.tile))
    }
}

private struct WeekBars: View {
    let bars: [DayBar]

    var body: some View {
        let maxMinutes = max(bars.map(\.minutes).max() ?? 0, 25)
        GeometryReader { geo in
            let chartHeight = geo.size.height - 40
            HStack(alignment: .bottom, spacing: 0) {
                ForEach(bars) { bar in
                    VStack(spacing: 4) {
                        Spacer(minLength: 0)
                        if bar.minutes > 0 {
                            Text("\(bar.minutes)")
                                .font(.caption2)
                                .foregroundStyle(Palette.subInk)
                        }
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(bar.isToday
                                  ? AnyShapeStyle(LinearGradient(colors: [Palette.accentLight, Palette.accent],
                                                                 startPoint: .top, endPoint: .bottom))
                                  : AnyShapeStyle(Palette.bar))
                            .frame(width: 26,
                                   height: max(4, chartHeight * CGFloat(bar.minutes) / CGFloat(maxMinutes)))
                        Text(bar.label)
                            .font(.caption)
                            .foregroundStyle(Palette.subInk)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }
}
