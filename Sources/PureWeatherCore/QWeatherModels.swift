import Foundation

// MARK: - 通用结构

/// 和风的 { value, unit } 结构
public struct QMeasure: Codable, Sendable {
    public var value: Double
    public var unit: String?

    public init(value: Double, unit: String? = nil) {
        self.value = value
        self.unit = unit
    }
}

public struct QCondition: Codable, Sendable {
    public var text: String
    public var code: String

    public init(text: String, code: String) {
        self.text = text
        self.code = code
    }
}

public struct QWindDirection: Codable, Sendable {
    public var degree: Int?
    public var compass: String?

    public init(degree: Int? = nil, compass: String? = nil) {
        self.degree = degree
        self.compass = compass
    }
}

public struct QWind: Codable, Sendable {
    public var direction: QWindDirection?
    public var speed: QMeasure?
    public var scale: Int?

    public init(direction: QWindDirection? = nil, speed: QMeasure? = nil, scale: Int? = nil) {
        self.direction = direction
        self.speed = speed
        self.scale = scale
    }
}

public struct QPrecipitation: Codable, Sendable {
    public var amount: QMeasure?
    public var intensity: QMeasure?
    /// 0–1 的比例
    public var probability: Double?
    /// rain / snow / ice / mixed / none / unknown
    public var type: String?

    public init(
        amount: QMeasure? = nil,
        intensity: QMeasure? = nil,
        probability: Double? = nil,
        type: String? = nil
    ) {
        self.amount = amount
        self.intensity = intensity
        self.probability = probability
        self.type = type
    }
}

// MARK: - 实时天气

public struct QCurrentResponse: Codable, Sendable {
    public var validTime: String?
    public var condition: QCondition?
    public var temperature: QMeasure?
    public var feelsLike: QMeasure?
    /// 0–1 的比例
    public var humidity: Double?
    public var wind: QWind?
    public var windGust: QMeasure?
    public var precipitation: QPrecipitation?
    public var pressure: QMeasure?
    public var visibility: QMeasure?
    public var dewPoint: QMeasure?
    public var cloudCover: Double?
    public var uvIndex: Int?

    public init() {}
}

// MARK: - 逐日预报

public struct QAstro: Codable, Sendable {
    public var sunrise: String?
    public var sunset: String?
    public var moonrise: String?
    public var moonset: String?
    /// new-moon / waxing-crescent / first-quarter / waxing-gibbous /
    /// full-moon / waning-gibbous / last-quarter / waning-crescent
    public var moonPhase: String?

    public init() {}
}

public struct QDayPart: Codable, Sendable {
    public var forecastStartTime: String?
    public var forecastEndTime: String?
    public var condition: QCondition?
    public var temperatureMax: QMeasure?
    public var temperatureMin: QMeasure?
    public var humidity: Double?
    public var wind: QWind?
    public var windGustMax: QMeasure?
    public var precipitation: QPrecipitation?
    public var cloudCover: Double?

    public init() {}
}

public struct QDay: Codable, Sendable {
    public var forecastStartTime: String?
    public var forecastEndTime: String?
    public var astro: QAstro?
    public var temperatureMax: QMeasure?
    public var temperatureMin: QMeasure?
    public var temperatureAvg: QMeasure?
    public var uvIndexMax: Int?
    public var daytime: QDayPart?
    public var nighttime: QDayPart?

    public init() {}
}

public struct QDailyResponse: Codable, Sendable {
    public var days: [QDay]

    public init(days: [QDay] = []) {
        self.days = days
    }
}

// MARK: - 逐小时预报

public struct QHour: Codable, Sendable {
    public var forecastTime: String?
    public var condition: QCondition?
    public var temperature: QMeasure?
    public var feelsLike: QMeasure?
    public var humidity: Double?
    public var wind: QWind?
    public var windGust: QMeasure?
    public var precipitation: QPrecipitation?
    public var pressure: QMeasure?
    public var visibility: QMeasure?
    public var dewPoint: QMeasure?
    public var cloudCover: Double?
    public var uvIndex: Int?

    public init() {}
}

public struct QHourlyResponse: Codable, Sendable {
    public var hours: [QHour]

    public init(hours: [QHour] = []) {
        self.hours = hours
    }
}

// MARK: - 城市搜索 / 坐标反查

public struct QGeoLocation: Codable, Sendable {
    public var name: String?
    public var id: String?
    public var lat: String?
    public var lon: String?
    /// 上级行政区划名称（通常是市）
    public var adm2: String?
    /// 一级行政区域名称（通常是省）
    public var adm1: String?
    public var country: String?
    public var tz: String?
    public var type: String?

    public init() {}
}

public struct QGeoLookupResponse: Codable, Sendable {
    public var code: String?
    public var location: [QGeoLocation]?

    public init() {}
}

// MARK: - 天气预警

public struct QAlertEventType: Codable, Sendable {
    public var name: String?
    public var code: String?

    public init() {}
}

public struct QAlertColor: Codable, Sendable {
    public var code: String?
    public var red: Double?
    public var green: Double?
    public var blue: Double?
    public var alpha: Double?

    public init() {}
}

public struct QAlert: Codable, Sendable {
    public var id: String?
    public var senderName: String?
    public var issuedTime: String?
    public var eventType: QAlertEventType?
    public var severity: String?
    public var color: QAlertColor?
    public var effectiveTime: String?
    public var expireTime: String?
    public var headline: String?
    public var description: String?
    public var instruction: String?

    public init() {}
}

public struct QAlertResponse: Codable, Sendable {
    public var alerts: [QAlert]?

    public init() {}
}

// MARK: - 空气质量

public struct QAirColor: Codable, Sendable {
    public var red: Double?
    public var green: Double?
    public var blue: Double?
    public var alpha: Double?

    public init() {}
}

public struct QPollutantRef: Codable, Sendable {
    public var code: String?
    public var name: String?
    public var fullName: String?

    public init() {}
}

public struct QAirAdvice: Codable, Sendable {
    public var generalPopulation: String?
    public var sensitivePopulation: String?

    public init() {}
}

public struct QAirHealth: Codable, Sendable {
    public var effect: String?
    public var advice: QAirAdvice?

    public init() {}
}

public struct QAirIndex: Codable, Sendable {
    public var code: String?
    public var name: String?
    public var aqi: Double?
    public var aqiDisplay: String?
    public var level: String?
    public var category: String?
    public var color: QAirColor?
    public var primaryPollutant: QPollutantRef?
    public var health: QAirHealth?

    public init() {}
}

public struct QAirPollutant: Codable, Sendable {
    public var code: String?
    public var name: String?
    public var fullName: String?
    public var concentration: QMeasure?

    public init() {}
}

public struct QAirQualityResponse: Codable, Sendable {
    public var indexes: [QAirIndex]?
    public var pollutants: [QAirPollutant]?

    public init() {}
}

// MARK: - 分钟级降水（旧版 v7 接口）

public struct QMinutelyPoint: Codable, Sendable {
    public var fxTime: String?
    /// 注意：和风这里返回的是字符串
    public var precip: String?
    /// rain / snow
    public var type: String?

    public init() {}
}

public struct QMinutelyResponse: Codable, Sendable {
    public var code: String?
    public var updateTime: String?
    public var summary: String?
    public var minutely: [QMinutelyPoint]?

    public init() {}
}

// MARK: - 错误响应

public struct QErrorBody: Codable, Sendable {
    public var status: Int?
    public var type: String?
    public var title: String?
    public var detail: String?

    public init() {}
}

public struct QErrorResponse: Codable, Sendable {
    public var error: QErrorBody?

    public init() {}
}
