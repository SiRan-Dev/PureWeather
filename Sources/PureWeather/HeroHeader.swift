import SwiftUI
import PureWeatherCore

/// 首屏大标题区。
/// 顺序按 iOS 27 中文版 Apple Weather：城市 → 温度 → 最高/最低 → 天气现象。
/// 关键是留白：Apple 在这块用了约 265pt 高度，四行信息之间是明显分离的。
struct HeroHeader: View {
    let bundle: WeatherBundle

    private var current: CurrentWeather { bundle.current }

    private let textShadow = Color.black.opacity(0.16)

    var body: some View {
        VStack(spacing: 0) {
            Text(bundle.cityName)
                .font(Theme.cityName)
                .foregroundStyle(.white.opacity(0.96))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .shadow(color: textShadow, radius: 3, y: 1)

            Text("\(Int(current.temperature.rounded()))°")
                .font(Theme.heroTemperature)
                .foregroundStyle(.white)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.vertical, -8)
                .padding(.top, 2)
                .shadow(color: textShadow, radius: 4, y: 1)

            Text("最高 \(Int(current.high.rounded()))°  最低 \(Int(current.low.rounded()))°")
                .font(Theme.heroRange)
                .foregroundStyle(.white.opacity(0.88))
                .padding(.top, 10)
                .shadow(color: textShadow, radius: 2, y: 1)

            Text(current.condition.label)
                .font(Theme.heroCondition)
                .foregroundStyle(.white.opacity(0.96))
                .padding(.top, 18)
                .shadow(color: textShadow, radius: 2, y: 1)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 22)
        .padding(.bottom, 26)
    }
}
