import Foundation
import Observation
import PureWeatherCore

/// 多城市天气数据，每个城市独立缓存。
@MainActor
@Observable
final class WeatherStore {

    enum Phase: Equatable {
        case idle
        case loading
        case loaded
        case failed(message: String, suggestion: String)
    }

    /// 缓存有效期，10 分钟
    static let cacheLifetime: TimeInterval = 600

    // 按城市 ID 存
    private(set) var bundles: [String: WeatherBundle] = [:]
    private(set) var phases: [String: Phase] = [:]
    private(set) var lastUpdated: [String: Date] = [:]
    private(set) var staleFlags: [String: Bool] = [:]

    // MARK: 缓存诊断（设置页展示）
    private(set) var lastCacheKey: String?
    private(set) var lastCacheHit = false
    private(set) var lastCacheAge: TimeInterval?

    private var config: QWeatherConfig?
    private let cache: WeatherCache

    init(cache: WeatherCache = WeatherCache(directory: WeatherCache.defaultDirectory())) {
        self.cache = cache
    }

    // MARK: - 查询

    func bundle(for cityID: String) -> WeatherBundle? {
        bundles[cityID]
    }

    func phase(for cityID: String) -> Phase {
        phases[cityID] ?? .idle
    }

    func isStale(_ cityID: String) -> Bool {
        staleFlags[cityID] ?? false
    }

    func configure(_ config: QWeatherConfig?) {
        self.config = config
    }

    // MARK: - 加载

    func refresh(
        cityID: String,
        latitude: Double,
        longitude: Double,
        cityName: String,
        force: Bool = false
    ) async {
        let key = CacheKey.forLocation(latitude: latitude, longitude: longitude)
        lastCacheKey = key

        // 1. 这个城市已经有数据，且还在有效期内
        if !force,
           bundles[cityID] != nil,
           let updated = lastUpdated[cityID],
           Date.now.timeIntervalSince(updated) < Self.cacheLifetime {
            return
        }

        // 2. 首次进入这个城市：先用磁盘缓存把界面填上
        if bundles[cityID] == nil {
            if let cached = cache.load(key: key) {
                lastCacheHit = true
                lastCacheAge = cached.age()
                bundles[cityID] = cached.bundle
                lastUpdated[cityID] = cached.savedAt
                staleFlags[cityID] = cached.age() >= Self.cacheLifetime
                phases[cityID] = .loaded

                if !force, staleFlags[cityID] == false {
                    return
                }
            } else if let latest = cache.loadLatest() {
                // 当前坐标没缓存，拿最近一次的兜底
                lastCacheHit = true
                lastCacheAge = latest.age()
                bundles[cityID] = latest.bundle
                lastUpdated[cityID] = latest.savedAt
                staleFlags[cityID] = true
                phases[cityID] = .loaded
            } else {
                lastCacheHit = false
                lastCacheAge = nil
            }
        }

        guard let config else {
            if bundles[cityID] == nil {
                phases[cityID] = .failed(
                    message: "还没有配置和风天气的 API。",
                    suggestion: "点右下角齿轮，填入 API Host 和凭据。"
                )
            }
            return
        }

        phases[cityID] = .loading

        let client = QWeatherClient(config: config)

        do {
            async let currentTask = client.current(latitude: latitude, longitude: longitude)
            async let dailyTask = client.daily(latitude: latitude, longitude: longitude, days: 7)
            async let hourlyTask = client.hourly(latitude: latitude, longitude: longitude, hours: 24)
            async let minutelyTask = client.minutely(latitude: latitude, longitude: longitude)
            async let airTask = client.airQuality(latitude: latitude, longitude: longitude)
            async let alertTask = client.alerts(latitude: latitude, longitude: longitude)

            let current = try await currentTask
            let daily = try await dailyTask
            let hourly = try await hourlyTask
            let minutely = try? await minutelyTask
            let air = try? await airTask
            let alerts = try? await alertTask

            let mapped = WeatherMapper.bundle(
                cityName: cityName,
                current: current,
                daily: daily,
                hourly: hourly,
                minutely: minutely,
                airQuality: air,
                alerts: alerts
            )

            guard !Task.isCancelled else { return }

            bundles[cityID] = mapped
            lastUpdated[cityID] = mapped.fetchedAt
            staleFlags[cityID] = false
            phases[cityID] = .loaded

            cache.save(mapped, key: key)
        } catch let error as QWeatherError {
            handleFailure(cityID: cityID, message: error.errorDescription ?? "加载失败", suggestion: error.suggestion)
        } catch {
            handleFailure(cityID: cityID, message: error.localizedDescription, suggestion: "稍后再试。")
        }
    }

    /// 清空缓存（设置页用）
    func clearCache() {
        cache.clear()
        bundles.removeAll()
        phases.removeAll()
        lastUpdated.removeAll()
        staleFlags.removeAll()
    }

    // MARK: - 内部

    private func handleFailure(cityID: String, message: String, suggestion: String) {
        if bundles[cityID] != nil {
            staleFlags[cityID] = true
            phases[cityID] = .loaded
        } else {
            phases[cityID] = .failed(message: message, suggestion: suggestion)
        }
    }
}
