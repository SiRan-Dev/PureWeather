import SwiftUI
import PureWeatherCore

/// 今日穿搭：把温度翻译成具体衣服，这是产品最想做的事
struct OutfitCard: View {
    let current: CurrentWeather

    private struct Item: Identifiable {
        let id = UUID()
        let title: String
        let value: String
        let icon: String
    }

    private var items: [Item] {
        let outfit = Self.outfit(for: current.apparentTemperature)
        return [
            Item(title: "上装", value: outfit.top, icon: "tshirt.fill"),
            Item(title: "下装", value: outfit.bottom, icon: "figure.stand"),
            Item(title: "外套", value: outfit.outer, icon: "wind"),
            Item(title: "雨具", value: current.condition.hasPrecipitation ? "需要带伞" : "不需要", icon: "umbrella.fill"),
        ]
    }

    private var temperatureRange: Double {
        current.high - current.low
    }

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 14) {
                CardTitle(text: "今日穿搭", subtitle: "体感 \(Int(current.apparentTemperature.rounded()))°")

                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                    spacing: 16
                ) {
                    ForEach(items) { item in
                        HStack(spacing: 10) {
                            Image(systemName: item.icon)
                                .font(.system(size: 17))
                                .foregroundStyle(.white.opacity(0.7))
                                .frame(width: 22)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(.system(size: 13))
                                    .foregroundStyle(.white.opacity(0.5))
                                Text(item.value)
                                    .font(.system(size: 17, weight: .regular))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                            }
                            Spacer(minLength: 0)
                        }
                    }
                }

                HStack(spacing: 6) {
                    Image(systemName: "thermometer.medium")
                        .font(.system(size: 12, weight: .semibold))
                    Text(temperatureRange >= 10
                         ? "昼夜温差 \(Int(temperatureRange.rounded()))°，早晚记得加衣"
                         : "昼夜温差 \(Int(temperatureRange.rounded()))°，温度比较稳定")
                        .font(.system(size: 13))
                }
                .foregroundStyle(.white.opacity(0.55))
            }
        }
    }

    /// 体感温度 → 穿衣建议（临时规则，M3 会移到 Core 里做成可测的引擎）
    private static func outfit(for feelsLike: Double) -> (top: String, bottom: String, outer: String) {
        switch feelsLike {
        case 28...:
            return ("短袖", "短裤 / 薄长裤", "不需要")
        case 24..<28:
            return ("短袖", "长裤", "不需要")
        case 18..<24:
            return ("薄长袖", "长裤", "薄外套")
        case 10..<18:
            return ("毛衣 / 卫衣", "长裤", "外套")
        case 0..<10:
            return ("保暖内搭", "加绒长裤", "厚外套")
        default:
            return ("保暖内衣", "羽绒裤", "羽绒服 + 围巾")
        }
    }
}
