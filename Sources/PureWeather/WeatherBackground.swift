import SwiftUI
import PureWeatherCore

/// 全屏天气背景：天空渐变 + 顶部一小团光源光晕。
/// 光晕必须收敛——之前半径 520、强度 0.95 把上半屏照成白色，白字完全看不清。
struct WeatherBackground: View {
    let condition: WeatherCondition
    let isDay: Bool

    var body: some View {
        let palette = WeatherPalette.palette(for: condition, isDay: isDay)
        let strength = palette.glowStrength

        ZStack {
            LinearGradient(
                colors: [palette.top, palette.middle, palette.bottom],
                startPoint: .top,
                endPoint: .bottom
            )

            if let glow = palette.glow, strength > 0 {
                RadialGradient(
                    stops: [
                        .init(color: glow.opacity(strength), location: 0.0),
                        .init(color: glow.opacity(strength * 0.55), location: 0.16),
                        .init(color: glow.opacity(strength * 0.22), location: 0.38),
                        .init(color: glow.opacity(strength * 0.05), location: 0.62),
                        .init(color: .clear, location: 0.85),
                    ],
                    center: palette.glowCenter,
                    startRadius: 0,
                    endRadius: palette.glowRadius
                )
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.6), value: condition)
        .animation(.easeInOut(duration: 0.6), value: isDay)
    }
}
