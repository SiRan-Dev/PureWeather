import Foundation

/// 和风天气现象码 → 内部统一枚举。
/// 码表见 https://dev.qweather.com/docs/api/weather/weather-conditions/
public enum WeatherIconMap {

    public static func condition(from code: String?) -> WeatherCondition {
        guard let code, let value = Int(code) else { return .cloudy }
        switch value {
        // 晴
        case 100, 150:
            return .clear
        // 多云 / 少云 / 晴间多云
        case 101, 102, 103, 151, 152, 153:
            return .partlyCloudy
        // 阴
        case 104:
            return .cloudy

        // 雷阵雨
        case 302, 303, 304:
            return .thunderstorm

        // 特大暴雨 / 大暴雨 / 暴雨 / 大雨 / 中到大雨 等强降水
        case 306, 307, 308, 310, 311, 312, 315, 316, 317, 318:
            return .heavyRain

        // 冻雨 / 雨夹雪 / 雨雪
        case 313, 404, 405, 406:
            return .sleet

        // 阵雨 / 小雨 / 毛毛雨 / 小到中雨 / 雨
        case 300, 301, 305, 309, 314, 399:
            return .drizzle

        // 雪
        case 400, 401, 402, 403, 407, 408, 409, 410, 499:
            return .snow

        // 雾类
        case 500, 501, 509, 510, 514, 515:
            return .fog

        // 霾 / 沙尘
        case 502, 503, 504, 507, 508, 511, 512, 513:
            return .haze

        default:
            return .cloudy
        }
    }
}

// MARK: - 风向

public enum WindDirectionMap {
    /// 和风的 16 方位代码 → 中文气象习惯说法。
    /// 不用「东东南」这种直译，中文标准是「东南偏东」。
    public static func label(_ compass: String?) -> String {
        switch compass?.lowercased() {
        case "n": "北"
        case "nne": "东北偏北"
        case "ne": "东北"
        case "ene": "东北偏东"
        case "e": "东"
        case "ese": "东南偏东"
        case "se": "东南"
        case "sse": "东南偏南"
        case "s": "南"
        case "ssw": "西南偏南"
        case "sw": "西南"
        case "wsw": "西南偏西"
        case "w": "西"
        case "wnw": "西北偏西"
        case "nw": "西北"
        case "nnw": "西北偏北"
        default: ""
        }
    }
}
