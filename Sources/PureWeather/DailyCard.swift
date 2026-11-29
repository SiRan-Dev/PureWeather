import SwiftUI
import PureWeatherCore

/// 未来 7 天：每行一条温度区间带，今天那行的条上会标出当前温度。
struct DailyCard: View {
    let days: [DailyForecast]
    let isDay: Bool
    var currentTemperature: Double? = nil

    private var globalLow: Double {
        days.map(\.low).min() ?? 0
    }

    private var globalHigh: Double {
        days.map(\.high).max() ?? 1
    }

    var body: some View {
        GlassCard(padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                CardTitle(text: "未来 7 天")

                if days.isEmpty {
                    Text("暂无逐日预报")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.5))
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 18)
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
                            row(index: index, day: day)
                            if index < days.count - 1 {
                                Rectangle()
                                    .fill(.white.opacity(0.10))
                                    .frame(height: 0.5)
                            }
                        }
                    }
                }
            }
        }
    }

    private func row(index: Int, day: DailyForecast) -> some View {
        HStack(spacing: 6) {
            Text(dayLabel(index: index, date: day.date))
                .font(.system(size: 20, weight: .regular))
                .foregroundStyle(.white.opacity(index == 0 ? 1.0 : 0.9))
                .frame(width: 54, alignment: .leading)

            Image(systemName: day.condition.symbol(isDay: true))
                .font(.system(size: 20))
                .symbolRenderingMode(.multicolor)
                .frame(width: 28)

            if let probability = day.precipitationProbability, probability >= 30 {
                Text("\(probability)%")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(red: 0.58, green: 0.87, blue: 1.0))
                    .frame(width: 36, alignment: .leading)
            } else {
                Color.clear.frame(width: 36)
            }

            Text("\(Int(day.low.rounded()))°")
                .font(Theme.rowValue)
                .foregroundStyle(.white.opacity(0.55))
                .frame(width: 36, alignment: .trailing)

            rangeBar(
                low: day.low,
                high: day.high,
                marker: index == 0 ? currentTemperature : nil
            )
            .padding(.horizontal, 4)

            Text("\(Int(day.high.rounded()))°")
                .font(Theme.rowValue)
                .foregroundStyle(.white)
                .frame(width: 36, alignment: .leading)
        }
        .frame(height: 46)
    }

    private func rangeBar(low: Double, high: Double, marker: Double?) -> some View {
        GeometryReader { geometry in
            let span = max(globalHigh - globalLow, 1)
            let start = (low - globalLow) / span
            let width = max((high - low) / span, 0.04)

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.white.opacity(0.16))
                    .frame(height: 6)

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.44, green: 0.84, blue: 1.0),
                                Color(red: 0.99, green: 0.85, blue: 0.40),
                                Color(red: 1.0, green: 0.58, blue: 0.38),
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(geometry.size.width * width, 10), height: 6)
                    .offset(x: geometry.size.width * start)

                if let marker {
                    let position = min(max((marker - globalLow) / span, 0), 1)
                    Circle()
                        .fill(.white)
                        .frame(width: 7, height: 7)
                        .shadow(color: .black.opacity(0.25), radius: 1, y: 0.5)
                        .offset(x: geometry.size.width * position - 3.5)
                }
            }
            .frame(height: 6)
        }
        .frame(height: 6)
    }

    private func dayLabel(index: Int, date: Date) -> String {
        if index == 0 { return Strings.today }
        return date.formatted(.dateTime.weekday(.abbreviated).locale(AppLocale.current))
    }
}
