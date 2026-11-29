import Foundation

/// 行政区完整名称表。
///
/// 和风 GeoAPI 返回的 `name` 是简写（「管城」「海淀」），
/// 但用户期望看到「管城回族区」「海淀区」这种完整行政区名。
///
/// 这里内置了一张 `LocationID → 完整名称` 的表，数据由两部分合并生成：
/// - 和风官方城市列表（LocationID → adcode）
/// - 国家统计局行政区划代码（adcode → 完整名称）
///
/// 共 2844 条，约 70KB。查不到时回退到和风的简写。
public enum DistrictNames {

    private static let table: [String: String] = loadTable()

    /// 按和风的 LocationID 查完整行政区名
    public static func fullName(forLocationID id: String?) -> String? {
        guard let id, !id.isEmpty else { return nil }
        return table[id]
    }

    /// 已加载的条目数，便于自检
    public static var count: Int { table.count }

    private static func loadTable() -> [String: String] {
        guard let url = Bundle.module.url(
            forResource: "ChinaDistricts",
            withExtension: "json"
        ),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: String].self, from: data)
        else {
            return [:]
        }
        return decoded
    }
}
