import Foundation

// MARK: - 配置

public struct QWeatherConfig: Sendable {
    /// 形如 https://abcxyz.qweatherapi.com
    public let host: String
    public let auth: any QWeatherAuthProvider
    /// 用于和风控制台的「应用限制」（iOS 应用）
    public let bundleID: String?

    public init(host: String, auth: any QWeatherAuthProvider, bundleID: String? = nil) {
        self.host = Self.normalizeHost(host)
        self.auth = auth
        self.bundleID = bundleID
    }

    /// 容错：允许用户只填域名（不带 https://），也允许末尾多一个斜杠
    static func normalizeHost(_ raw: String) -> String {
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        while value.hasSuffix("/") { value.removeLast() }
        let lower = value.lowercased()
        if !lower.hasPrefix("http://") && !lower.hasPrefix("https://") {
            value = "https://" + value
        }
        return value
    }

    public var isValid: Bool {
        guard let url = URL(string: host), url.host() != nil else { return false }
        return true
    }
}

// MARK: - 错误

public enum QWeatherError: Error, Sendable, LocalizedError {
    case notConfigured
    case invalidHost
    case http(Int)
    case api(title: String, detail: String)
    case decoding(String)
    case network(String)
    case authMisconfigured(String)

    public var errorDescription: String? {
        switch self {
        case .notConfigured:
            "还没有配置和风天气的 API。"
        case .invalidHost:
            "API Host 格式不对，应该形如 abcxyz.qweatherapi.com。"
        case .http(let code):
            "服务器返回了 \(code)。"
        case .api(let title, let detail):
            detail.isEmpty ? title : "\(title)：\(detail)"
        case .decoding:
            "返回的数据格式和预期不一致。"
        case .network(let message):
            "网络请求失败：\(message)"
        case .authMisconfigured(let message):
            message
        }
    }

    /// 设置页里给用户的下一步建议
    public var suggestion: String {
        switch self {
        case .notConfigured:
            "去「设置 → 数据源」填写 API Host 和凭据。"
        case .invalidHost:
            "Host 在控制台的「项目管理」里，形如 abcxyz.qweatherapi.com。"
        case .http(401), .api:
            "检查凭据是否正确，或者这个凭据有没有权限访问该接口。"
        case .http(403):
            "凭据可能已失效或超出配额。"
        case .http(429):
            "请求太频繁，今天的免费额度可能用完了。"
        case .http(let code) where code >= 500:
            "服务端出问题了，稍后再试。"
        case .http:
            "稍后再试，或者检查一下凭据的权限。"
        case .decoding:
            "可能是 API 版本变了，需要更新 App。"
        case .network:
            "检查网络连接，或者稍后重试。"
        case .authMisconfigured:
            "去「设置 → 数据源」补全认证信息。"
        }
    }
}

// MARK: - 客户端

public struct QWeatherClient: Sendable {

    public let config: QWeatherConfig
    private let session: URLSession

    /// 断网时不要傻等。`waitsForConnectivity = false` 会让请求立即失败，
    /// 8 秒的请求超时也比默认的 60 秒友好得多。
    private static let sharedSession: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 8
        configuration.timeoutIntervalForResource = 12
        configuration.waitsForConnectivity = false
        return URLSession(configuration: configuration)
    }()

    public init(config: QWeatherConfig, session: URLSession? = nil) {
        self.config = config
        self.session = session ?? Self.sharedSession
    }

    // MARK: 接口

    /// 实时天气
    public func current(latitude: Double, longitude: Double) async throws -> QCurrentResponse {
        try await get("/weather/v1/current/\(coord(latitude))/\(coord(longitude))")
    }

    /// 每日预报，days 支持 1–10
    public func daily(latitude: Double, longitude: Double, days: Int = 7) async throws -> QDailyResponse {
        try await get(
            "/weather/v1/daily/\(coord(latitude))/\(coord(longitude))",
            query: ["days": "\(min(max(days, 1), 10))"]
        )
    }

    /// 逐小时预报，hours 支持 1–240
    public func hourly(latitude: Double, longitude: Double, hours: Int = 24) async throws -> QHourlyResponse {
        try await get(
            "/weather/v1/hourly/\(coord(latitude))/\(coord(longitude))",
            query: ["hours": "\(min(max(hours, 1), 240))"]
        )
    }

    /// 实时空气质量
    public func airQuality(latitude: Double, longitude: Double) async throws -> QAirQualityResponse {
        try await get("/airquality/v1/current/\(coord(latitude))/\(coord(longitude))")
    }

    /// 实时天气预警
    public func alerts(latitude: Double, longitude: Double) async throws -> QAlertResponse {
        try await get("/weatheralert/v1/current/\(coord(latitude))/\(coord(longitude))")
    }

    /// 坐标反查地名（GeoAPI）。
    /// 参数是 **经度在前**：`location=lon,lat`
    public func lookupCity(latitude: Double, longitude: Double) async throws -> QGeoLookupResponse {
        let response: QGeoLookupResponse = try await get(
            "/geo/v2/city/lookup",
            query: [
                "location": "\(coord(longitude)),\(coord(latitude))",
                "number": "1",
            ]
        )

        if let code = response.code, code != "200" {
            throw QWeatherError.api(title: "地名查询失败", detail: "错误码 \(code)")
        }
        return response
    }

    /// 按名称搜索城市
    public func searchCities(query: String, number: Int = 10) async throws -> QGeoLookupResponse {
        let response: QGeoLookupResponse = try await get(
            "/geo/v2/city/lookup",
            query: [
                "location": query,
                "number": "\(min(max(number, 1), 20))",
            ]
        )

        if let code = response.code, code != "200" {
            throw QWeatherError.api(title: "搜索失败", detail: "错误码 \(code)")
        }
        return response
    }

    /// 连通性自检：只请求一次实时天气，用于设置页的「测试连接」
    public func ping(latitude: Double = 39.92, longitude: Double = 116.41) async throws -> QCurrentResponse {
        try await current(latitude: latitude, longitude: longitude)
    }

    /// 分钟级降水：中国区域，未来 2 小时，每 5 分钟一个点。
    /// 这是旧版 v7 接口，坐标顺序是 **经度在前**，和 v1 相反。
    public func minutely(latitude: Double, longitude: Double) async throws -> QMinutelyResponse {
        let response: QMinutelyResponse = try await get(
            "/v7/minutely/5m",
            query: ["location": "\(coord(longitude)),\(coord(latitude))"]
        )

        // 旧版接口用业务码而不是 HTTP 状态码
        if let code = response.code, code != "200" {
            throw QWeatherError.api(
                title: "分钟级降水不可用",
                detail: "错误码 \(code)"
            )
        }
        return response
    }

    // MARK: 内部

    /// 和风要求最多两位小数
    private func coord(_ value: Double) -> String {
        String(format: "%.2f", value)
    }

    private func get<T: Decodable>(
        _ path: String,
        query: [String: String] = [:]
    ) async throws -> T {
        guard config.isValid, var components = URLComponents(string: config.host) else {
            throw QWeatherError.invalidHost
        }

        components.path = path
        if !query.isEmpty {
            components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }

        guard let url = components.url else { throw QWeatherError.invalidHost }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        do {
            for (field, value) in try await config.auth.authorizationHeaders() {
                request.setValue(value, forHTTPHeaderField: field)
            }
        } catch {
            throw QWeatherError.authMisconfigured("生成认证信息失败：\(error.localizedDescription)")
        }

        request.setValue("gzip", forHTTPHeaderField: "Accept-Encoding")
        // 和风控制台的「应用限制 → iOS 应用」靠这个字段校验来源
        if let bundleID = config.bundleID, !bundleID.isEmpty {
            request.setValue(bundleID, forHTTPHeaderField: "X-iOS-Bundle-Id")
        }
        request.timeoutInterval = 20

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw QWeatherError.network(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw QWeatherError.network("响应无效")
        }

        guard (200..<300).contains(http.statusCode) else {
            if let decoded = try? JSONDecoder().decode(QErrorResponse.self, from: data),
               let body = decoded.error {
                throw QWeatherError.api(
                    title: body.title ?? "请求失败",
                    detail: body.detail ?? ""
                )
            }
            throw QWeatherError.http(http.statusCode)
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw QWeatherError.decoding(String(describing: error))
        }
    }
}
