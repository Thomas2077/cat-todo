import SwiftUI
import UIKit
import AudioToolbox

enum BatongTheme {
    // MARK: - Core Brand Palette (from Batong the Cat)
    /// 奶油白 · 毛 (#F5F2EC)
    static let creamBackground = Color(hex: "F5F2EC")
    /// 卡片纯白 (#FFFFFF)
    static let cardWhite = Color.white
    /// 重点灰 · 脸 (#22252E)
    static let inkPrimary = Color(hex: "22252E")
    /// 次级灰文案
    static let inkSecondary = Color(hex: "767880")
    /// 弱化占位灰
    static let inkMuted = Color(hex: "A3A19B")
    /// 眼睛蓝 · 待办 (#3B6D9E)
    static let eyeBlue = Color(hex: "3B6D9E")
    /// 毯子红 · 番茄 (#B7322B)
    static let blanketRed = Color(hex: "B7322B")
    /// 森林绿 · 休息/学习辅助色 (#3A764F)
    static let sageGreen = Color(hex: "3A764F")
    /// 八筒棕 (#7F7569)
    static let catTaupe = Color(hex: "7F7569")
    /// 暖灰槽底色（进度条底槽、搜索框底色、分段选择器底色）
    static let warmSlot = Color(hex: "E8E4DC")
    /// 分割细线
    static let hairline = Color(hex: "EFECE6")

    // MARK: - Preset List Color Options
    struct ListColorOption: Identifiable, Equatable {
        let id: String
        let name: String
        let hex: String
        var color: Color { Color(hex: hex) }
    }

    static let listPalette: [ListColorOption] = [
        ListColorOption(id: "blue", name: "眼睛蓝", hex: "3B6D9E"),
        ListColorOption(id: "green", name: "竹叶绿", hex: "3A764F"),
        ListColorOption(id: "taupe", name: "八筒棕", hex: "7F7569"),
        ListColorOption(id: "red", name: "毯子红", hex: "B7322B"),
        ListColorOption(id: "amber", name: "暖阳橘", hex: "CF823A"),
        ListColorOption(id: "plum", name: "梅子紫", hex: "7C5B8E")
    ]

    // MARK: - Typography
    /// 中文标题/正文字体：优先使用 Noto Sans SC，平滑回退至 PingFang SC / 系统字体
    static func font(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        let customName: String
        switch weight {
        case .bold, .heavy, .black:
            customName = "NotoSansSC-Bold"
        case .semibold, .medium:
            customName = "NotoSansSC-Medium"
        default:
            customName = "NotoSansSC-Regular"
        }
        if UIFont(name: customName, size: size) != nil {
            return .custom(customName, size: size)
        }
        return .system(size: size, weight: weight, design: .default)
    }

    /// 数字与计时器字体：优先使用 Space Grotesk，回退等宽圆润数字字体防抖动
    static func numericFont(size: CGFloat, weight: Font.Weight = .bold) -> Font {
        let customName = (weight == .bold || weight == .semibold) ? "SpaceGrotesk-Bold" : "SpaceGrotesk-Medium"
        if UIFont(name: customName, size: size) != nil {
            return Font.custom(customName, size: size).monospacedDigit()
        }
        return Font.system(size: size, weight: weight, design: .rounded).monospacedDigit()
    }
}

// MARK: - Color Hex Helper
extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch cleaned.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 59, 109, 158)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: Double(a) / 255.0
        )
    }
}

// MARK: - Haptics & Sound Feedback
enum BatongFeedback {
    static func lightTap(enabled: Bool = true) {
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func mediumTap(enabled: Bool = true) {
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func success(hapticsEnabled: Bool = true, soundEnabled: Bool = false) {
        if hapticsEnabled {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        if soundEnabled {
            AudioServicesPlaySystemSound(1013)
        }
    }
}
