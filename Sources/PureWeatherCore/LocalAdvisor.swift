import Foundation

/// 本地天气建议引擎。
///
/// 不联网也能给出「穿什么、要不要带伞」的结论，同时作为 AI 不可用时的兜底。
/// 纯逻辑，可在 Linux 上跑测试。
public enum LocalAdvisor {

    public struct Advice: Sendable, Equatable {
        /// 一句话结论，例如「早晚温差 12°，注意增减衣物」
        public var headline: String
        /// 具体建议，例如「薄长袖加薄外套，不用带伞」
        public var advice: String
        /// 是否建议带伞
        public var needsUmbrella: Bool

        public init(headline: String, advice: String, needsUmbrella: Bool) {
            self.headline = headline
            self.advice = advice
            self.needsUmbrella = needsUmbrella
        }
    }

    public static func advice(for bundle: WeatherBundle) -> Advice {
        let current = bundle.current
        let range = current.high - current.low
        let umbrella = needsUmbrella(bundle)

        return Advice(
            headline: headline(for: bundle, range: range, umbrella: umbrella),
            advice: "\(outfitText(for: current.apparentTemperature))，\(umbrella ? "记得带伞" : "不用带伞")",
            needsUmbrella: umbrella
        )
    }

    // MARK: - 带伞判断

    static func needsUmbrella(_ bundle: WeatherBundle) -> Bool {
        if let minute = bundle.minutely, minute.willRain {
            return true
        }
        if bundle.current.condition.hasPrecipitation {
            return true
        }
        // 未来 6 小时内有较高降水概率
        let upcoming = bundle.hourly.prefix(6)
        return upcoming.contains { ($0.precipitationProbability ?? 0) >= 50 }
    }

    // MARK: - 结论

    static func headline(for bundle: WeatherBundle, range: Double, umbrella: Bool) -> String {
        let current = bundle.current

        if umbrella {
            if let minute = bundle.minutely, minute.willRain, !minute.summary.isEmpty {
                return minute.summary
            }
            return "今天有雨，出门记得带伞"
        }

        if range >= 10 {
            return "早晚温差 \(Int(range.rounded()))°，注意增减衣物"
        }

        if current.apparentTemperature >= 30 {
            return "今天偏热，注意防暑补水"
        }

        if current.apparentTemperature <= 5 {
            return "天气寒冷，注意保暖"
        }

        if let air = bundle.airQuality, air.level >= 4 {
            return "空气不太好，减少户外活动"
        }

        switch current.condition {
        case .clear:
            return "天气不错，适合出门"
        case .partlyCloudy:
            return "白天舒适，适合出门"
        case .cloudy, .overcast:
            return "云比较多，体感温和"
        case .fog, .haze:
            return "能见度不高，出行当心"
        case .snow, .sleet, .hail:
            return "有雪，路面可能湿滑"
        default:
            return current.condition.label
        }
    }

    // MARK: - 穿衣

    static func outfitText(for feelsLike: Double) -> String {
        switch feelsLike {
        case 30...:
            return "短袖短裤"
        case 26..<30:
            return "短袖"
        case 22..<26:
            return "短袖或薄长袖"
        case 18..<22:
            return "薄长袖"
        case 14..<18:
            return "薄长袖加薄外套"
        case 10..<14:
            return "毛衣或卫衣加外套"
        case 5..<10:
            return "厚外套"
        case 0..<5:
            return "厚外套加保暖内搭"
        default:
            return "羽绒服加围巾手套"
        }
    }
}
