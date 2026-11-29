import Foundation

// MARK: - 天气现象

/// 统一的天气现象枚举。
/// 各数据源（和风 / Open-Meteo）的天气码都映射到这里，界面只认这一套。
public enum WeatherCondition: String, Codable, Sendable, CaseIterable {
    case clear
    case partlyCloudy
    case cloudy
    case overcast
    case fog
    case haze
    case drizzle
    case rain
    case heavyRain
    case thunderstorm
    case snow
    case sleet
    case hail

    /// SF Symbol 名称（白天）
    public var daySymbol: String {
        switch self {
        case .clear: "sun.max.fill"
        case .partlyCloudy: "cloud.sun.fill"
        case .cloudy: "cloud.fill"
        case .overcast: "smoke.fill"
        case .fog: "cloud.fog.fill"
        case .haze: "sun.haze.fill"
        case .drizzle: "cloud.drizzle.fill"
        case .rain: "cloud.rain.fill"
        case .heavyRain: "cloud.heavyrain.fill"
        case .thunderstorm: "cloud.bolt.rain.fill"
        case .snow: "cloud.snow.fill"
        case .sleet: "cloud.sleet.fill"
        case .hail: "cloud.hail.fill"
        }
    }

    /// SF Symbol 名称（夜间）
    public var nightSymbol: String {
        switch self {
        case .clear: "moon.stars.fill"
        case .partlyCloudy: "cloud.moon.fill"
        default: daySymbol
        }
    }

    public func symbol(isDay: Bool) -> String {
        isDay ? daySymbol : nightSymbol
    }

    /// 中文名称
    public var label: String {
        switch self {
        case .clear: "晴"
        case .partlyCloudy: "多云"
        case .cloudy: "阴"
        case .overcast: "阴"
        case .fog: "雾"
        case .haze: "霾"
        case .drizzle: "小雨"
        case .rain: "雨"
        case .heavyRain: "大雨"
        case .thunderstorm: "雷雨"
        case .snow: "雪"
        case .sleet: "雨夹雪"
        case .hail: "冰雹"
        }
    }

    /// 是否有降水
    public var hasPrecipitation: Bool {
        switch self {
        case .drizzle, .rain, .heavyRain, .thunderstorm, .snow, .sleet, .hail: true
        default: false
        }
    }
}

// MARK: - 实况

public struct CurrentWeather: Codable, Sendable, Hashable {
    public var temperature: Double
    public var apparentTemperature: Double
    public var condition: WeatherCondition
    public var humidity: Int
    public var windDirection: String
    public var windScale: Int
    public var high: Double
    public var low: Double
    public var isDay: Bool

    // 以下为可选的环境细节
    /// 能见度，公里
    public var visibility: Double?
    /// 海平面气压，hPa
    public var pressure: Double?
    public var uvIndex: Int?
    public var dewPoint: Double?
    /// 云量百分比
    public var cloudCover: Int?

    public init(
        temperature: Double,
        apparentTemperature: Double,
        condition: WeatherCondition,
        humidity: Int,
        windDirection: String,
        windScale: Int,
        high: Double,
        low: Double,
        isDay: Bool,
        visibility: Double? = nil,
        pressure: Double? = nil,
        uvIndex: Int? = nil,
        dewPoint: Double? = nil,
        cloudCover: Int? = nil
    ) {
        self.temperature = temperature
        self.apparentTemperature = apparentTemperature
        self.condition = condition
        self.humidity = humidity
        self.windDirection = windDirection
        self.windScale = windScale
        self.high = high
        self.low = low
        self.isDay = isDay
        self.visibility = visibility
        self.pressure = pressure
        self.uvIndex = uvIndex
        self.dewPoint = dewPoint
        self.cloudCover = cloudCover
    }
}

// MARK: - 逐小时

public struct HourlyForecast: Codable, Sendable, Identifiable, Hashable {
    public var id: Date { time }
    public var time: Date
    public var temperature: Double
    public var condition: WeatherCondition
    public var precipitationProbability: Int?

    public init(time: Date, temperature: Double, condition: WeatherCondition, precipitationProbability: Int? = nil) {
        self.time = time
        self.temperature = temperature
        self.condition = condition
        self.precipitationProbability = precipitationProbability
    }
}

// MARK: - 逐日

public struct DailyForecast: Codable, Sendable, Identifiable, Hashable {
    public var id: Date { date }
    public var date: Date
    public var high: Double
    public var low: Double
    public var condition: WeatherCondition
    public var precipitationProbability: Int?
    public var sunrise: Date?
    public var sunset: Date?

    public init(
        date: Date,
        high: Double,
        low: Double,
        condition: WeatherCondition,
        precipitationProbability: Int? = nil,
        sunrise: Date? = nil,
        sunset: Date? = nil
    ) {
        self.date = date
        self.high = high
        self.low = low
        self.condition = condition
        self.precipitationProbability = precipitationProbability
        self.sunrise = sunrise
        self.sunset = sunset
    }
}

// MARK: - 天气预警

public struct WeatherAlert: Codable, Sendable, Identifiable, Hashable {
    public var id: String
    /// 例如「大风」
    public var eventName: String
    /// 例如「临桂区气象台更新大风蓝色预警信号」
    public var headline: String
    public var sender: String?
    public var issuedAt: Date?
    public var expiresAt: Date?
    public var detail: String?
    public var instruction: String?
    /// unknown / minor / moderate / severe / extreme
    public var severity: String?
    /// white / gray / green / blue / yellow / amber / orange / red / purple / black
    public var colorCode: String?

    public init(
        id: String,
        eventName: String,
        headline: String,
        sender: String? = nil,
        issuedAt: Date? = nil,
        expiresAt: Date? = nil,
        detail: String? = nil,
        instruction: String? = nil,
        severity: String? = nil,
        colorCode: String? = nil
    ) {
        self.id = id
        self.eventName = eventName
        self.headline = headline
        self.sender = sender
        self.issuedAt = issuedAt
        self.expiresAt = expiresAt
        self.detail = detail
        self.instruction = instruction
        self.severity = severity
        self.colorCode = colorCode
    }
}

// MARK: - 空气质量

public struct AirQuality: Codable, Sendable, Hashable {
    public var aqi: Int
    /// 1–6，对应优、良、轻度、中度、重度、严重
    public var level: Int
    public var category: String
    public var primaryPollutant: String?
    public var pm25: Double?
    public var pm10: Double?

    public init(
        aqi: Int,
        level: Int,
        category: String,
        primaryPollutant: String? = nil,
        pm25: Double? = nil,
        pm10: Double? = nil
    ) {
        self.aqi = aqi
        self.level = level
        self.category = category
        self.primaryPollutant = primaryPollutant
        self.pm25 = pm25
        self.pm10 = pm10
    }
}

// MARK: - 分钟级降水

public struct MinutePoint: Codable, Sendable, Identifiable, Hashable {
    public var id: Date { time }
    public var time: Date
    /// 该 5 分钟时段的降水量（mm）
    public var precip: Double
    /// rain / snow
    public var type: String

    public init(time: Date, precip: Double, type: String) {
        self.time = time
        self.precip = precip
        self.type = type
    }
}

public struct MinutePrecipitation: Codable, Sendable {
    /// 和风给的描述，例如「95分钟后雨就停了」
    public var summary: String
    public var points: [MinutePoint]
    public var updatedAt: Date

    public init(summary: String, points: [MinutePoint], updatedAt: Date = .now) {
        self.summary = summary
        self.points = points
        self.updatedAt = updatedAt
    }

    /// 未来两小时是否真的会有降水
    public var willRain: Bool {
        points.contains { $0.precip > 0.01 }
    }
}

// MARK: - 聚合

public struct WeatherBundle: Codable, Sendable {
    public var cityName: String
    public var current: CurrentWeather
    public var hourly: [HourlyForecast]
    public var daily: [DailyForecast]
    public var minutely: MinutePrecipitation?
    public var airQuality: AirQuality?
    public var alerts: [WeatherAlert]
    public var fetchedAt: Date

    public init(
        cityName: String,
        current: CurrentWeather,
        hourly: [HourlyForecast],
        daily: [DailyForecast],
        minutely: MinutePrecipitation? = nil,
        airQuality: AirQuality? = nil,
        alerts: [WeatherAlert] = [],
        fetchedAt: Date = .now
    ) {
        self.cityName = cityName
        self.current = current
        self.hourly = hourly
        self.daily = daily
        self.minutely = minutely
        self.airQuality = airQuality
        self.alerts = alerts
        self.fetchedAt = fetchedAt
    }
}
