import Foundation

/// 中国大陆坐标系转换。
///
/// iOS 的 CoreLocation 返回 **WGS-84**，而和风天气在中国大陆要求 **GCJ-02**，
/// 两者相差约 300–500 米。天气数据是 1 公里网格，偏移影响不大，
/// 但反查地名时可能落到隔壁行政区，所以还是转一下更准。
///
/// 算法是公开的 GCJ-02 加偏公式，纯计算，不需要任何地图 SDK。
public enum CoordinateTransform {

    private static let a = 6378245.0
    private static let ee = 0.00669342162296594323

    /// WGS-84 → GCJ-02。境外坐标原样返回。
    public static func wgs84ToGCJ02(
        latitude: Double,
        longitude: Double
    ) -> (latitude: Double, longitude: Double) {
        guard !isOutOfChina(latitude: latitude, longitude: longitude) else {
            return (latitude, longitude)
        }

        var deltaLat = transformLat(x: longitude - 105.0, y: latitude - 35.0)
        var deltaLon = transformLon(x: longitude - 105.0, y: latitude - 35.0)

        let radLat = latitude / 180.0 * .pi
        var magic = sin(radLat)
        magic = 1 - ee * magic * magic
        let sqrtMagic = sqrt(magic)

        deltaLat = (deltaLat * 180.0) / ((a * (1 - ee)) / (magic * sqrtMagic) * .pi)
        deltaLon = (deltaLon * 180.0) / (a / sqrtMagic * cos(radLat) * .pi)

        return (latitude + deltaLat, longitude + deltaLon)
    }

    /// 粗略判断是否在中国境外
    static func isOutOfChina(latitude: Double, longitude: Double) -> Bool {
        longitude < 72.004 || longitude > 137.8347
            || latitude < 0.8293 || latitude > 55.8271
    }

    private static func transformLat(x: Double, y: Double) -> Double {
        var ret = -100.0 + 2.0 * x + 3.0 * y + 0.2 * y * y + 0.1 * x * y + 0.2 * sqrt(abs(x))
        ret += (20.0 * sin(6.0 * x * .pi) + 20.0 * sin(2.0 * x * .pi)) * 2.0 / 3.0
        ret += (20.0 * sin(y * .pi) + 40.0 * sin(y / 3.0 * .pi)) * 2.0 / 3.0
        ret += (160.0 * sin(y / 12.0 * .pi) + 320.0 * sin(y * .pi / 30.0)) * 2.0 / 3.0
        return ret
    }

    private static func transformLon(x: Double, y: Double) -> Double {
        var ret = 300.0 + x + 2.0 * y + 0.1 * x * x + 0.1 * x * y + 0.1 * sqrt(abs(x))
        ret += (20.0 * sin(6.0 * x * .pi) + 20.0 * sin(2.0 * x * .pi)) * 2.0 / 3.0
        ret += (20.0 * sin(x * .pi) + 40.0 * sin(x / 3.0 * .pi)) * 2.0 / 3.0
        ret += (150.0 * sin(x / 12.0 * .pi) + 300.0 * sin(x / 30.0 * .pi)) * 2.0 / 3.0
        return ret
    }
}
