import SwiftUI
import PureWeatherCore

/// 每种天气现象对应一组渐变色。
/// 关键原则：整体亮度要中等偏暗，保证白色文字可读。
/// 光源只做「顶部中央一小团」，不能把整片天空照亮。
enum WeatherPalette {

    struct Palette {
        var top: Color
        var middle: Color
        var bottom: Color
        /// 光源光晕，nil 表示不画
        var glow: Color?
        /// 光晕中心，y 允许为负（放在屏幕外一点，只露出上半部分）
        var glowCenter: UnitPoint
        /// 光晕在中心处的强度
        var glowStrength: Double
        /// 光晕半径
        var glowRadius: CGFloat
    }

    static func palette(for condition: WeatherCondition, isDay: Bool) -> Palette {
        guard isDay else { return night }
        switch condition {
        case .clear, .haze:
            return Palette(
                top: Color(red: 0.30, green: 0.54, blue: 0.75),
                middle: Color(red: 0.24, green: 0.46, blue: 0.67),
                bottom: Color(red: 0.18, green: 0.37, blue: 0.55),
                glow: Color(red: 1.0, green: 0.98, blue: 0.92),
                glowCenter: UnitPoint(x: 0.52, y: -0.04),
                glowStrength: 0.72,
                glowRadius: 330
            )
        case .partlyCloudy:
            return Palette(
                top: Color(red: 0.30, green: 0.47, blue: 0.64),
                middle: Color(red: 0.25, green: 0.41, blue: 0.57),
                bottom: Color(red: 0.19, green: 0.33, blue: 0.47),
                glow: Color(red: 1.0, green: 0.97, blue: 0.90),
                glowCenter: UnitPoint(x: 0.58, y: -0.05),
                glowStrength: 0.55,
                glowRadius: 300
            )
        case .cloudy, .overcast:
            return Palette(
                top: Color(red: 0.34, green: 0.39, blue: 0.44),
                middle: Color(red: 0.28, green: 0.33, blue: 0.38),
                bottom: Color(red: 0.22, green: 0.26, blue: 0.31),
                glow: nil,
                glowCenter: .top,
                glowStrength: 0,
                glowRadius: 0
            )
        case .fog:
            return Palette(
                top: Color(red: 0.44, green: 0.47, blue: 0.50),
                middle: Color(red: 0.37, green: 0.40, blue: 0.43),
                bottom: Color(red: 0.30, green: 0.33, blue: 0.36),
                glow: nil,
                glowCenter: .top,
                glowStrength: 0,
                glowRadius: 0
            )
        case .drizzle, .rain:
            return Palette(
                top: Color(red: 0.26, green: 0.32, blue: 0.38),
                middle: Color(red: 0.21, green: 0.27, blue: 0.33),
                bottom: Color(red: 0.16, green: 0.22, blue: 0.28),
                glow: nil,
                glowCenter: .top,
                glowStrength: 0,
                glowRadius: 0
            )
        case .heavyRain, .thunderstorm:
            return Palette(
                top: Color(red: 0.20, green: 0.23, blue: 0.29),
                middle: Color(red: 0.15, green: 0.18, blue: 0.24),
                bottom: Color(red: 0.11, green: 0.14, blue: 0.19),
                glow: Color(red: 0.55, green: 0.66, blue: 0.88),
                glowCenter: UnitPoint(x: 0.68, y: -0.06),
                glowStrength: 0.40,
                glowRadius: 280
            )
        case .snow, .sleet, .hail:
            return Palette(
                top: Color(red: 0.46, green: 0.52, blue: 0.59),
                middle: Color(red: 0.39, green: 0.45, blue: 0.52),
                bottom: Color(red: 0.32, green: 0.38, blue: 0.45),
                glow: Color(red: 0.96, green: 0.98, blue: 1.0),
                glowCenter: UnitPoint(x: 0.50, y: -0.04),
                glowStrength: 0.50,
                glowRadius: 300
            )
        }
    }

    private static let night = Palette(
        top: Color(red: 0.11, green: 0.17, blue: 0.28),
        middle: Color(red: 0.08, green: 0.12, blue: 0.21),
        bottom: Color(red: 0.05, green: 0.08, blue: 0.15),
        glow: Color(red: 0.58, green: 0.68, blue: 0.96),
        glowCenter: UnitPoint(x: 0.58, y: -0.02),
        glowStrength: 0.36,
        glowRadius: 280
    )
}
