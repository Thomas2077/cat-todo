import SwiftUI

// 绘本森林主题：苔藓绿 + 暖金色林间光，颜色和网页原型一致。
// 放在单独的命名空间里，避免和 App 里其他颜色定义冲突。

extension Color {
    init(batongHex hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

enum StorybookTheme {
    // 界面
    static let background = Color(batongHex: 0xE7ECD6)
    static let surface = Color(batongHex: 0xFBF7EA)
    static let surface2 = Color(batongHex: 0xECE6D0)
    static let ink = Color(batongHex: 0x34402A)
    static let inkSoft = Color(batongHex: 0x6F7A5C)
    static let accent = Color(batongHex: 0x5F8A4C)        // 苔藓绿，主按钮
    static let accentDeep = Color(batongHex: 0x476E38)
    static let activeRow = Color(batongHex: 0xE4EED3)     // 当前任务高亮
    static let barIdle = Color(batongHex: 0xD8CFB6)       // 统计柱子
    static let warm = Color(batongHex: 0xD9775F)          // 小蘑菇红，只做点缀
    static let gold = Color(batongHex: 0xFFF0AA)

    // 八筒
    static let furCream = Color(batongHex: 0xFBF5E8)
    static let furPoint = Color(batongHex: 0x8A7563)
    static let eye = Color(batongHex: 0x4AA3B5)

    static let cornerRadius: CGFloat = 22

    /// 整页背景：上方一团暖金色的光，往下渐变成浅绿和米色
    static var pageBackground: some View {
        ZStack {
            LinearGradient(
                colors: [Color(batongHex: 0xD9E4C0), Color(batongHex: 0xEEF0DD), Color(batongHex: 0xF5F1E2)],
                startPoint: .top, endPoint: .bottom
            )
            RadialGradient(
                colors: [Color(batongHex: 0xFFF0AA, opacity: 0.7), .clear],
                center: UnitPoint(x: 0.3, y: -0.1), startRadius: 0, endRadius: 420
            )
        }
        .ignoresSafeArea()
    }
}

/// 卡片：奶白底、细细的苔藓绿边、柔和阴影
struct StorybookCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: StorybookTheme.cornerRadius, style: .continuous)
                    .fill(StorybookTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: StorybookTheme.cornerRadius, style: .continuous)
                    .stroke(Color(batongHex: 0x8AA64A, opacity: 0.25), lineWidth: 1)
            )
            .shadow(color: Color(batongHex: 0x34402A, opacity: 0.12), radius: 15, y: 8)
    }
}

extension View {
    func storybookCard() -> some View { modifier(StorybookCard()) }
}

/// 主按钮：苔藓绿胶囊
struct StorybookButtonStyle: ButtonStyle {
    var prominent = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
            .foregroundStyle(prominent ? Color.white : StorybookTheme.ink)
            .background(
                Capsule().fill(prominent
                    ? (configuration.isPressed ? StorybookTheme.accentDeep : StorybookTheme.accent)
                    : StorybookTheme.surface2)
            )
            .shadow(color: prominent ? StorybookTheme.accent.opacity(0.35) : .clear, radius: 6, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}
