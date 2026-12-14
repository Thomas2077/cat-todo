import Foundation

/// 八筒的状态。
/// - idle: 发呆（眨眼、呼吸、尾巴慢慢摆）
/// - play: 没在计时的时候，伸爪抓头顶的逗猫棒
/// - focus: 专注中，盯着毛线球
/// - sleep: 休息中，闭眼打盹冒 Zzz
/// - happy: 完成一个番茄，眯眼笑、蹦跳、冒爱心（建议显示 4 秒）
enum BatongMood: String, CaseIterable, Identifiable {
    case idle, play, focus, sleep, happy

    var id: String { rawValue }

    /// 以后换成 Gemini 出的图：在 Assets 里放同名图片即可，比如 batong_play
    var assetName: String { "batong_\(rawValue)" }

    var label: String {
        switch self {
        case .idle: return "发呆中"
        case .play: return "抓逗猫棒"
        case .focus: return "陪你专注"
        case .sleep: return "休息打盹"
        case .happy: return "完成啦"
        }
    }

    /// 番茄钟上方气泡里的话
    var line: String {
        switch self {
        case .idle: return "喵～选个任务，开始专注吧"
        case .play: return "喵～玩够了，开始专注吧"
        case .focus: return "八筒在旁边盯着你哦"
        case .sleep: return "休息一下，八筒先睡会儿 zZ"
        case .happy: return "完成一个番茄！八筒好开心"
        }
    }
}
