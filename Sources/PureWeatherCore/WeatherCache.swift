import Foundation

/// 带时间戳的天气快照
public struct CachedWeather: Codable, Sendable {
    public var bundle: WeatherBundle
    public var savedAt: Date

    public init(bundle: WeatherBundle, savedAt: Date) {
        self.bundle = bundle
        self.savedAt = savedAt
    }

    /// 距离保存时刻过了多久
    public func age(from now: Date = .now) -> TimeInterval {
        now.timeIntervalSince(savedAt)
    }
}

/// 磁盘缓存。
///
/// 目的有两个：
/// 1. 打开 App 秒出内容，不用等网络
/// 2. 省 API 额度——和风每月 5 万次，每次刷新要 7 个请求
public struct WeatherCache: Sendable {

    private let directory: URL

    public init(directory: URL) {
        self.directory = directory
        try? FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
    }

    /// 默认放在 Caches 目录，系统空间紧张时可以清理，符合天气数据易过期的特性
    public static func defaultDirectory() -> URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return base.appendingPathComponent("WeatherCache", isDirectory: true)
    }

    public func load(key: String) -> CachedWeather? {
        let url = fileURL(for: key)
        guard let data = try? Data(contentsOf: url) else {
            #if DEBUG
            print("[WeatherCache] load miss key=\(key)")
            #endif
            return nil
        }
        let cached = try? JSONDecoder().decode(CachedWeather.self, from: data)
        #if DEBUG
        print("[WeatherCache] load hit key=\(key) age=\(Int(cached?.age() ?? 0))s")
        #endif
        return cached
    }

    public func save(_ bundle: WeatherBundle, key: String) {
        let payload = CachedWeather(bundle: bundle, savedAt: .now)
        guard let data = try? JSONEncoder().encode(payload) else {
            #if DEBUG
            print("[WeatherCache] encode failed key=\(key)")
            #endif
            return
        }
        do {
            try data.write(to: fileURL(for: key), options: .atomic)
            #if DEBUG
            print("[WeatherCache] save ok key=\(key) bytes=\(data.count)")
            #endif
        } catch {
            #if DEBUG
            print("[WeatherCache] save failed key=\(key) error=\(error)")
            #endif
        }
    }

    public func remove(key: String) {
        try? FileManager.default.removeItem(at: fileURL(for: key))
    }

    /// 读最近一次写入的缓存，不管坐标。
    ///
    /// 用在「当前坐标没有缓存」的兜底场景：断网、定位失败、或者用户换了位置。
    /// 有数据总比白屏好，调用方会把 `isStale` 标记为 true。
    public func loadLatest() -> CachedWeather? {
        let manager = FileManager.default
        guard let files = try? manager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            return nil
        }

        let sorted = files
            .filter { $0.pathExtension == "json" }
            .compactMap { url -> (URL, Date)? in
                guard let values = try? url.resourceValues(forKeys: [.contentModificationDateKey]),
                      let date = values.contentModificationDate
                else { return nil }
                return (url, date)
            }
            .sorted { $0.1 > $1.1 }

        for (url, _) in sorted {
            guard let data = try? Data(contentsOf: url),
                  let cached = try? JSONDecoder().decode(CachedWeather.self, from: data)
            else { continue }
            return cached
        }
        return nil
    }

    public func clear() {
        try? FileManager.default.removeItem(at: directory)
        try? FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
    }

    private func fileURL(for key: String) -> URL {
        directory.appendingPathComponent("\(key).json", isDirectory: false)
    }
}

// MARK: - 缓存键

public enum CacheKey {
    /// 用坐标做键。
    ///
    /// 只保留**一位小数**（约 11 公里）。定位精度是公里级，
    /// 每次拿到的坐标会有几百米浮动，保留两位小数容易跨过取整边界
    /// 导致缓存永远命不中。天气数据本身是 1 公里网格，
    /// 11 公里的粒度完全够用。
    public static func forLocation(latitude: Double, longitude: Double) -> String {
        String(format: "weather_%.1f_%.1f", latitude, longitude)
    }
}
