import SwiftUI
import PureWeatherCore

/// 未来 2 小时分钟级降水。
/// 有雨时画柱状图，没雨时只留一行文字，不占图表高度。
struct MinuteRainCard: View {
    let minute: MinutePrecipitation

    private var maxPrecip: Double {
        max(minute.points.map(\.precip).max() ?? 0, 0.1)
    }

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                CardTitle(text: "未来 2 小时", subtitle: minute.summary)

                if minute.willRain {
                    chart
                    axis
                }
            }
        }
    }

    // MARK: - 图表

    private var chart: some View {
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(minute.points) { point in
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(barColor(point.precip))
                    .frame(maxWidth: .infinity)
                    .frame(height: barHeight(point.precip))
            }
        }
        .frame(height: 66)
    }

    private func barHeight(_ precip: Double) -> CGFloat {
        let base: CGFloat = 5
        guard precip > 0.01 else { return base }
        let ratio = min(precip / maxPrecip, 1)
        return base + CGFloat(ratio) * 61
    }

    private func barColor(_ precip: Double) -> Color {
        guard precip > 0.01 else { return .white.opacity(0.14) }
        let ratio = min(precip / maxPrecip, 1)
        return Color(red: 0.44, green: 0.80, blue: 1.0)
            .opacity(0.5 + 0.5 * ratio)
    }

    private var axis: some View {
        HStack {
            Text("现在")
            Spacer()
            Text("1 小时")
            Spacer()
            Text("2 小时")
        }
        .font(.system(size: 11, weight: .medium))
        .foregroundStyle(.white.opacity(0.45))
    }
}
