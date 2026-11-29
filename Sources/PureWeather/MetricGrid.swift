import SwiftUI
import PureWeatherCore

/// 环境指标 2 列网格。
/// 结构对齐 Apple Weather 的指标卡：小标题(13) → 大数值(40) → 副标题(20) → 底部说明(14)。
struct MetricGrid: View {
    let current: CurrentWeather
    let airQuality: AirQuality?

    private let columns = [
        GridItem(.flexible(), spacing: Theme.cardSpacing),
        GridItem(.flexible(), spacing: Theme.cardSpacing),
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: Theme.cardSpacing) {
            metric(
                title: "空气质量",
                value: airQuality.map { "\($0.aqi)" } ?? "—",
                detail: airQuality?.category ?? "暂无数据",
                note: airNote,
                icon: "aqi.medium",
                accent: aqiColor
            )
            metric(
                title: "风速",
                value: "\(current.windScale) 级",
                detail: current.windDirection.isEmpty ? "—" : current.windDirection + "风",
                note: windNote,
                icon: "wind",
                accent: .white.opacity(0.75)
            )
            metric(
                title: "湿度",
                value: "\(current.humidity)%",
                detail: current.dewPoint.map { "露点 \(Int($0.rounded()))°" } ?? "—",
                note: humidityNote,
                icon: "humidity.fill",
                accent: Color(red: 0.55, green: 0.86, blue: 1.0)
            )
            metric(
                title: "能见度",
                value: current.visibility.map { String(format: "%.0f", $0) } ?? "—",
                detail: "公里",
                note: visibilityNote,
                icon: "eye.fill",
                accent: .white.opacity(0.75)
            )
        }
    }

    // MARK: - 文案

    private var airNote: String {
        guard let airQuality else { return "暂时拿不到空气质量数据" }
        if let pollutant = airQuality.primaryPollutant, airQuality.level > 1 {
            return "首要污染物 \(pollutant)"
        }
        switch airQuality.level {
        case 1: return "空气很干净，放心出门"
        case 2: return "空气质量可接受"
        case 3: return "敏感人群减少户外活动"
        default: return "建议戴口罩，减少户外停留"
        }
    }

    private var windNote: String {
        switch current.windScale {
        case 0...2: return "微风，体感舒适"
        case 3...4: return "有点风，骑车注意"
        case 5...6: return "风较大，注意防风"
        default: return "风力很强，尽量减少外出"
        }
    }

    private var humidityNote: String {
        switch current.humidity {
        case ..<40: return "空气偏干，记得补水"
        case 40...70: return "湿度适中，体感舒服"
        default: return "比较潮湿，注意通风"
        }
    }

    private var visibilityNote: String {
        guard let visibility = current.visibility else { return "—" }
        switch visibility {
        case 20...: return "视野非常好"
        case 10..<20: return "视野良好"
        case 5..<10: return "能见度一般"
        default: return "能见度较差，出行当心"
        }
    }

    private var aqiColor: Color {
        guard let level = airQuality?.level else { return .white.opacity(0.75) }
        switch level {
        case 1: return Color(red: 0.36, green: 0.86, blue: 0.56)
        case 2: return Color(red: 0.99, green: 0.84, blue: 0.36)
        case 3: return Color(red: 0.99, green: 0.62, blue: 0.31)
        case 4: return Color(red: 0.96, green: 0.38, blue: 0.38)
        case 5: return Color(red: 0.82, green: 0.42, blue: 0.76)
        default: return Color(red: 0.72, green: 0.32, blue: 0.38)
        }
    }

    // MARK: - 卡片

    private func metric(
        title: String,
        value: String,
        detail: String,
        note: String,
        icon: String,
        accent: Color
    ) -> some View {
        GlassCard(padding: 14) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 5) {
                    Image(systemName: icon)
                        .font(.system(size: 12))
                    Text(title)
                        .font(.system(size: 13))
                    Spacer(minLength: 0)
                }
                .foregroundStyle(.white.opacity(0.55))

                Spacer(minLength: 12)

                Text(value)
                    .font(.system(size: 40, weight: .regular))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                Text(detail)
                    .font(.system(size: 20, weight: .regular))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Spacer(minLength: 12)

                Text(note)
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.72))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 104, alignment: .topLeading)
        }
    }
}
