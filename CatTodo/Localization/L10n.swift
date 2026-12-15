import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case system = "system"
    case zhHans = "zh-Hans"
    case en = "en"
    case ja = "ja"

    var id: String { rawValue }

    var nativeName: String {
        switch self {
        case .system: return L10n.tr("lang.system")
        case .zhHans: return "简体中文"
        case .en: return "English"
        case .ja: return "日本語"
        }
    }

    var resolvedCode: String {
        switch self {
        case .zhHans: return "zh-Hans"
        case .en: return "en"
        case .ja: return "ja"
        case .system:
            let preferred = Locale.preferredLanguages.first ?? "zh-Hans"
            if preferred.hasPrefix("ja") { return "ja" }
            if preferred.hasPrefix("en") { return "en" }
            return "zh-Hans"
        }
    }

    var locale: Locale {
        switch self {
        case .system: return Locale(identifier: resolvedCode)
        case .zhHans: return Locale(identifier: "zh_CN")
        case .en: return Locale(identifier: "en_US")
        case .ja: return Locale(identifier: "ja_JP")
        }
    }
}

enum L10n {
    private static var currentCode: String = {
        let saved = UserDefaults.standard.string(forKey: "batong_appLanguage") ?? AppLanguage.system.rawValue
        return (AppLanguage(rawValue: saved) ?? .system).resolvedCode
    }()

    static func updateLanguage(_ language: AppLanguage) {
        currentCode = language.resolvedCode
    }

    static var activeCode: String { currentCode }

    static var activeLocale: Locale {
        switch currentCode {
        case "en": return Locale(identifier: "en_US")
        case "ja": return Locale(identifier: "ja_JP")
        default: return Locale(identifier: "zh_CN")
        }
    }

    static func tr(_ key: String) -> String {
        if let path = Bundle.main.path(forResource: currentCode, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            let value = bundle.localizedString(forKey: key, value: nil, table: nil)
            if value != key { return value }
        }
        return Bundle.main.localizedString(forKey: key, value: key, table: nil)
    }

    static func tr(_ key: String, _ args: CVarArg...) -> String {
        let format = tr(key)
        return String(format: format, locale: activeLocale, arguments: args)
    }

    static func formatDuration(_ minutes: Int) -> String {
        if minutes < 60 {
            return tr("duration.mins", minutes)
        }
        let h = minutes / 60
        let m = minutes % 60
        if m == 0 {
            return tr("duration.hours", h)
        }
        return tr("duration.hours_mins", h, m)
    }

    static func formatDateHeader(_ date: Date = .now) -> String {
        let formatter = DateFormatter()
        formatter.locale = activeLocale
        switch currentCode {
        case "en":
            formatter.dateFormat = "MMM d · EEEE"
        case "ja":
            formatter.dateFormat = "M月d日 · EEEE"
        default:
            formatter.dateFormat = "M月d日 · EEEE"
        }
        return formatter.string(from: date)
    }

    static func formatShortDue(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return tr("date.today") }
        if cal.isDateInTomorrow(date) { return tr("date.tomorrow") }
        let formatter = DateFormatter()
        formatter.locale = activeLocale
        formatter.dateFormat = currentCode == "en" ? "MMM d" : "M月d日"
        return formatter.string(from: date)
    }

    static func weekdayShortSymbols() -> [String] {
        switch currentCode {
        case "en": return ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        case "ja": return ["日", "月", "火", "水", "木", "金", "土"]
        default: return ["日", "一", "二", "三", "四", "五", "六"]
        }
    }

    static func weekdayPrefix(_ symbol: String) -> String {
        switch currentCode {
        case "en": return symbol
        case "ja": return symbol
        default: return "周\(symbol)"
        }
    }
}
