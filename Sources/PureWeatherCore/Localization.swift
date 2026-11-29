import Foundation

/// 应用的本地化基准。
///
/// 目前只有中文文案，所以统一用这个 locale 格式化日期，
/// 避免出现「今天」+「Mon」这种中英混排。
/// 之后要支持多语言时，把这里换成跟随系统，并把文案迁到 String Catalog。
public enum AppLocale {
    public static let current = Locale(identifier: "zh_CN")
}

/// 集中管理的中文文案。
/// 暂时是常量，等做多语言时整体替换成 `String(localized:)`。
public enum Strings {
    // 通用
    public static let now = "现在"
    public static let today = "今天"

    // Hero
    public static let highTemperaturePrefix = "最高"
    public static let lowTemperaturePrefix = "最低"
}
