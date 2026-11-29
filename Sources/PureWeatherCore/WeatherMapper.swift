import Foundation

/// 把和风的原始响应转成内部统一的 `WeatherBundle`。
/// 所有字段都是 Optional，缺哪项界面也不会崩。
public enum WeatherMapper {

    public static func bundle(
        cityName: String,
        current: QCurrentResponse,
        daily: QDailyResponse,
        hourly: QHourlyResponse,
        minutely: QMinutelyResponse? = nil,
        airQuality: QAirQualityResponse? = nil,
        alerts: QAlertResponse? = nil,
        now: Date = .now
    ) -> WeatherBundle {
        let todayAstro = daily.days.first?.astro
        let sunrise = parseDate(todayAstro?.sunrise)
        let sunset = parseDate(todayAstro?.sunset)

        let isDay: Bool
        if let sunrise, let sunset {
            isDay = now >= sunrise && now < sunset
        } else {
            isDay = true
        }

        let weatherCurrent = CurrentWeather(
            temperature: current.temperature?.value ?? 0,
            apparentTemperature: current.feelsLike?.value ?? current.temperature?.value ?? 0,
            condition: WeatherIconMap.condition(from: current.condition?.code),
            humidity: percent(current.humidity),
            windDirection: WindDirectionMap.label(current.wind?.direction?.compass),
            windScale: current.wind?.scale ?? 0,
            high: daily.days.first?.temperatureMax?.value ?? 0,
            low: daily.days.first?.temperatureMin?.value ?? 0,
            isDay: isDay,
            visibility: current.visibility.map { $0.value / 1000 },
            pressure: current.pressure?.value,
            uvIndex: current.uvIndex,
            dewPoint: current.dewPoint?.value,
            cloudCover: current.cloudCover.map { Int(($0 * 100).rounded()) }
        )

        let hours: [HourlyForecast] = hourly.hours.compactMap { item in
            guard let time = parseDate(item.forecastTime) else { return nil }
            return HourlyForecast(
                time: time,
                temperature: item.temperature?.value ?? 0,
                condition: WeatherIconMap.condition(from: item.condition?.code),
                precipitationProbability: item.precipitation?.probability.map(percent)
            )
        }

        let days: [DailyForecast] = daily.days.compactMap { item in
            guard let date = parseDate(item.forecastStartTime) else { return nil }
            let code = item.daytime?.condition?.code ?? item.nighttime?.condition?.code
            return DailyForecast(
                date: date,
                high: item.temperatureMax?.value ?? 0,
                low: item.temperatureMin?.value ?? 0,
                condition: WeatherIconMap.condition(from: code),
                precipitationProbability: item.daytime?.precipitation?.probability.map(percent),
                sunrise: parseDate(item.astro?.sunrise),
                sunset: parseDate(item.astro?.sunset)
            )
        }

        return WeatherBundle(
            cityName: cityName,
            current: weatherCurrent,
            hourly: hours,
            daily: days,
            minutely: mapMinutely(minutely, now: now),
            airQuality: mapAirQuality(airQuality),
            alerts: mapAlerts(alerts),
            fetchedAt: now
        )
    }

    // MARK: - 预警

    private static func mapAlerts(_ raw: QAlertResponse?) -> [WeatherAlert] {
        guard let raw, let list = raw.alerts else { return [] }

        return list.compactMap { item in
            guard let id = item.id,
                  let headline = item.headline,
                  !headline.isEmpty
            else { return nil }

            return WeatherAlert(
                id: id,
                eventName: item.eventType?.name ?? "天气",
                headline: headline,
                sender: item.senderName,
                issuedAt: parseDate(item.issuedTime),
                expiresAt: parseDate(item.expireTime),
                detail: item.description,
                instruction: item.instruction,
                severity: item.severity,
                colorCode: item.color?.code
            )
        }
    }

    // MARK: - 空气质量

    private static func mapAirQuality(_ raw: QAirQualityResponse?) -> AirQuality? {
        guard let raw, let indexes = raw.indexes, !indexes.isEmpty else { return nil }

        // 优先中国标准，其次美国 EPA（同样是 0–500 的整数），最后兜底第一个
        let index = indexes.first { $0.code == "cn-mee" }
            ?? indexes.first { $0.code == "us-epa" }
            ?? indexes[0]

        let level = Int(index.level ?? "") ?? 1
        let aqi = Int((index.aqi ?? 0).rounded())

        let pm25 = raw.pollutants?.first { $0.code == "pm2p5" }?.concentration?.value
        let pm10 = raw.pollutants?.first { $0.code == "pm10" }?.concentration?.value

        return AirQuality(
            aqi: aqi,
            level: level,
            category: categoryName(level: level),
            primaryPollutant: index.primaryPollutant?.name,
            pm25: pm25,
            pm10: pm10
        )
    }

    /// 和风只给 level，中文等级自己映射
    static func categoryName(level: Int) -> String {
        switch level {
        case 1: "优"
        case 2: "良"
        case 3: "轻度污染"
        case 4: "中度污染"
        case 5: "重度污染"
        default: "严重污染"
        }
    }

    // MARK: - 分钟级降水

    private static func mapMinutely(_ raw: QMinutelyResponse?, now: Date) -> MinutePrecipitation? {
        guard let raw, let list = raw.minutely, !list.isEmpty else { return nil }

        let points: [MinutePoint] = list.compactMap { item in
            guard let time = parseDate(item.fxTime) else { return nil }
            // precip 是字符串，可能是 "" 或 "0.15"
            let value = Double(item.precip ?? "") ?? 0
            return MinutePoint(time: time, precip: value, type: item.type ?? "rain")
        }

        guard !points.isEmpty else { return nil }

        return MinutePrecipitation(
            summary: raw.summary ?? "",
            points: points,
            updatedAt: parseDate(raw.updateTime) ?? now
        )
    }

    // MARK: - 工具

    /// 和风返回的是 0–1 的比例
    private static func percent(_ ratio: Double?) -> Int {
        guard let ratio else { return 0 }
        return Int((ratio * 100).rounded())
    }

    /// 和风时间格式形如 `2024-05-31T03:15Z`，**没有秒**。
    /// `ISO8601FormatStyle` 默认要求秒，直接解析会全部失败，
    /// 导致 compactMap 把每一条预报都丢掉（卡片变空白）。
    /// 所以先把缺的秒补上再解析。
    static func parseDate(_ raw: String?) -> Date? {
        guard let raw, !raw.isEmpty else { return nil }
        let normalized = insertingSecondsIfNeeded(raw)
        return try? Date.ISO8601FormatStyle().parse(normalized)
    }

    /// `2024-05-31T03:15Z` → `2024-05-31T03:15:00Z`
    /// `2024-05-31T03:15+08:00` → `2024-05-31T03:15:00+08:00`
    static func insertingSecondsIfNeeded(_ value: String) -> String {
        guard let tIndex = value.firstIndex(of: "T") else { return value }

        let afterT = value.index(after: tIndex)
        let rest = value[afterT...]

        // 时间部分到 Z / + / - 为止
        let zoneStart = rest.firstIndex { $0 == "Z" || $0 == "+" || $0 == "-" } ?? rest.endIndex
        let timePart = rest[..<zoneStart]

        // 只有一个冒号说明缺秒
        guard timePart.filter({ $0 == ":" }).count == 1 else { return value }

        let insertIndex = value.index(afterT, offsetBy: timePart.count)
        var result = value
        result.insert(contentsOf: ":00", at: insertIndex)
        return result
    }
}
