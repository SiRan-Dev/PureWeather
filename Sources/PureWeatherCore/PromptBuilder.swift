import Foundation

/// 把天气数据压成提示词。纯逻辑，可测。
public enum PromptBuilder {

    /// AI 页的快捷提问
    public enum Preset: String, CaseIterable, Sendable, Identifiable {
        case outfit
        case rain
        case travel

        public var id: String { rawValue }

        public var title: String {
            switch self {
            case .outfit: "穿衣"
            case .rain: "带伞"
            case .travel: "出行"
            }
        }

        public var icon: String {
            switch self {
            case .outfit: "tshirt.fill"
            case .rain: "umbrella.fill"
            case .travel: "figure.walk"
            }
        }

        public var prompt: String {
            switch self {
            case .outfit:
                "根据今天的天气，告诉我该穿什么。分早晚说，具体到上装、下装、外套，需要的话加上配件。"
            case .rain:
                "今天会下雨吗？大概什么时候？我需要带伞吗？"
            case .travel:
                "今天适合出门吗？哪个时间段最好？有什么要注意的？"
            }
        }
    }

    // MARK: - 系统提示

    public static func systemPrompt(for bundle: WeatherBundle) -> String {
        """
        你是一个贴心的天气助手，说话简短、具体、口语化。
        不要复述温度数字，直接给结论和建议。回答控制在三句话以内。

        以下是用户所在地的实时天气：
        \(context(for: bundle))
        """
    }

    // MARK: - 上下文压缩

    public static func context(for bundle: WeatherBundle) -> String {
        var lines: [String] = []
        let current = bundle.current

        let timeText = bundle.fetchedAt.formatted(
            .dateTime.month().day().hour().minute().locale(AppLocale.current)
        )
        lines.append("【\(bundle.cityName) · \(timeText) · \(current.condition.label)】")

        lines.append(
            "当前 \(Int(current.temperature.rounded()))°C，"
            + "体感 \(Int(current.apparentTemperature.rounded()))°C，"
            + "湿度 \(current.humidity)%，"
            + "\(current.windDirection)风 \(current.windScale) 级"
        )

        lines.append("今日 \(Int(current.low.rounded()))–\(Int(current.high.rounded()))°C")

        let upcoming = bundle.hourly.prefix(6)
        if !upcoming.isEmpty {
            let parts = upcoming.map { hour in
                let label = hour.time.formatted(.dateTime.hour().locale(AppLocale.current))
                return "\(label) \(Int(hour.temperature.rounded()))°"
            }
            lines.append("未来 6 小时：\(parts.joined(separator: " / "))")
        }

        if let minute = bundle.minutely, minute.willRain, !minute.summary.isEmpty {
            lines.append("降水：\(minute.summary)")
        } else if let today = bundle.daily.first, let probability = today.precipitationProbability {
            lines.append("降水：今日降水概率 \(probability)%")
        }

        if let air = bundle.airQuality {
            lines.append("空气：AQI \(air.aqi) \(air.category)")
        }

        if let alert = bundle.alerts.first {
            lines.append("预警：\(alert.headline)")
        }

        return lines.joined(separator: "\n")
    }
}
