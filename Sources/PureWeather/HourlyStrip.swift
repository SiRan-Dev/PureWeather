import SwiftUI
import PureWeatherCore

/// 未来 24 小时横向滚动
struct HourlyStrip: View {
    let hours: [HourlyForecast]
    let isDay: Bool

    private var displayHours: [HourlyForecast] {
        Array(hours.prefix(24))
    }

    /// 只要有一小时的降水概率达到阈值，就整列显示概率；
    /// 全都没有的话，连这一行的高度都不留。
    private var showsPrecipitation: Bool {
        displayHours.contains { ($0.precipitationProbability ?? 0) >= Self.precipitationThreshold }
    }

    private static let precipitationThreshold = 30

    var body: some View {
        GlassCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                CardTitle(text: "未来 24 小时")

                if displayHours.isEmpty {
                    emptyHint("暂无逐小时数据")
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 0) {
                            ForEach(Array(displayHours.enumerated()), id: \.element.id) { index, hour in
                                column(index: index, hour: hour)
                            }
                        }
                    }
                }
            }
        }
    }

    private func emptyHint(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 15))
            .foregroundStyle(.white.opacity(0.5))
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, 18)
    }

    private func column(index: Int, hour: HourlyForecast) -> some View {
        VStack(spacing: 8) {
            Text(index == 0 ? Strings.now : hour.time.formatted(.dateTime.hour().locale(AppLocale.current)))
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white.opacity(index == 0 ? 1.0 : 0.85))
                .lineLimit(1)

            Image(systemName: hour.condition.symbol(isDay: isDay))
                .font(.system(size: 24))
                .symbolRenderingMode(.multicolor)
                .frame(height: 28)

            Text("\(Int(hour.temperature.rounded()))°")
                .font(.system(size: 20, weight: .regular))
                .foregroundStyle(.white)

            if showsPrecipitation {
                Group {
                    if let probability = hour.precipitationProbability,
                       probability >= Self.precipitationThreshold {
                        Text("\(probability)%")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(red: 0.55, green: 0.86, blue: 1.0))
                    } else {
                        Color.clear
                    }
                }
                .frame(height: 16)
            }
        }
        .frame(width: 64)
    }
}
