import Foundation

/// 演示用假数据。真实数据接入前，用它把界面搭起来。
public enum SampleData {

    public static let shanghai: WeatherBundle = makeShanghai()

    private static func makeShanghai() -> WeatherBundle {
        let calendar = Calendar.current
        let now = Date.now
        let startOfHour = calendar.dateInterval(of: .hour, for: now)?.start ?? now

        let hourlyConditions: [WeatherCondition] = [
            .partlyCloudy, .partlyCloudy, .cloudy, .cloudy,
            .cloudy, .rain, .rain, .partlyCloudy,
            .partlyCloudy, .clear, .clear, .clear,
            .partlyCloudy, .cloudy, .cloudy, .cloudy,
            .partlyCloudy, .clear, .clear, .partlyCloudy,
            .cloudy, .cloudy, .partlyCloudy, .partlyCloudy,
        ]

        let hourlyTemps: [Double] = [
            23, 23, 24, 25,
            25, 24, 22, 21,
            20, 19, 18, 18,
            19, 21, 23, 25,
            26, 26, 25, 24,
            23, 22, 21, 21,
        ]

        let hourly: [HourlyForecast] = (0..<24).map { i in
            HourlyForecast(
                time: calendar.date(byAdding: .hour, value: i, to: startOfHour) ?? now,
                temperature: hourlyTemps[i],
                condition: hourlyConditions[i],
                precipitationProbability: i >= 5 && i <= 7 ? 70 : 10
            )
        }

        let dailyConditions: [WeatherCondition] = [
            .partlyCloudy, .rain, .cloudy, .clear, .clear, .partlyCloudy, .cloudy,
        ]
        let highs: [Double] = [26, 22, 24, 27, 28, 26, 23]
        let lows: [Double] = [18, 15, 16, 19, 20, 18, 17]
        let precip: [Int?] = [10, 80, 30, 0, 0, 20, 40]

        let daily: [DailyForecast] = (0..<7).map { i in
            let date = calendar.date(byAdding: .day, value: i, to: calendar.startOfDay(for: now)) ?? now
            return DailyForecast(
                date: date,
                high: highs[i],
                low: lows[i],
                condition: dailyConditions[i],
                precipitationProbability: precip[i],
                sunrise: calendar.date(bySettingHour: 6, minute: 42, second: 0, of: date),
                sunset: calendar.date(bySettingHour: 17, minute: 12, second: 0, of: date)
            )
        }

        return WeatherBundle(
            cityName: "上海",
            current: CurrentWeather(
                temperature: 23,
                apparentTemperature: 21,
                condition: .partlyCloudy,
                humidity: 68,
                windDirection: "东北",
                windScale: 3,
                high: 26,
                low: 18,
                isDay: true
            ),
            hourly: hourly,
            daily: daily
        )
    }

    // MARK: - 其他天气（预览画廊用）

    public static func sample(for condition: WeatherCondition, isDay: Bool = true) -> WeatherBundle {
        var bundle = shanghai
        bundle.current.condition = condition
        bundle.current.isDay = isDay
        return bundle
    }
}
