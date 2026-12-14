import SwiftUI

/// 绘本森林配色。八筒形象本身在 Theme/BatongView.swift，可单独替换。
enum Palette {
    static let backgroundTop = Color(rgb: 0xF1ECC0)
    static let backgroundMid = Color(rgb: 0xE9EDD6)
    static let backgroundBottom = Color(rgb: 0xF4F0E3)

    static let card = Color(rgb: 0xFAF7EC)
    static let tile = Color(rgb: 0xE7ECD6)
    static let field = Color(rgb: 0xE9EDD8)
    static let fieldBorder = Color(rgb: 0xE2DCC6)

    static let accent = Color(rgb: 0x5E8C4A)
    static let accentLight = Color(rgb: 0x8DB46F)
    static let accentSoft = Color(rgb: 0xE3ECD2)

    static let ink = Color(rgb: 0x2F3A27)
    static let subInk = Color(rgb: 0x6F735F)
    static let mutedInk = Color(rgb: 0x9A9888)

    static let bar = Color(rgb: 0xDCD2BC)
    static let secondaryButton = Color(rgb: 0xEFE8D6)
    static let bubble = Color(rgb: 0xEFE9D8)
    static let doneCheck = Color(rgb: 0x5A4A45)

    static var background: LinearGradient {
        LinearGradient(colors: [backgroundTop, backgroundMid, backgroundBottom],
                       startPoint: .top, endPoint: .bottom)
    }
}

extension Color {
    init(rgb: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((rgb >> 16) & 0xFF) / 255,
                  green: Double((rgb >> 8) & 0xFF) / 255,
                  blue: Double(rgb & 0xFF) / 255,
                  opacity: opacity)
    }
}

/// 卡片外观：圆角 + 柔和投影
struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Palette.card)
                    .shadow(color: Color(rgb: 0x6B6A3A, opacity: 0.10), radius: 18, x: 0, y: 8)
            )
    }
}

extension View {
    func card() -> some View { modifier(CardStyle()) }
}
