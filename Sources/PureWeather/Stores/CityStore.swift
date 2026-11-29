import Foundation
import Observation
import PureWeatherCore

/// 用户保存的城市
struct SavedCity: Codable, Sendable, Identifiable, Hashable {
    /// 「当前位置」用固定 id，其余用和风的 LocationID
    var id: String
    var name: String
    var latitude: Double
    var longitude: Double
    var isCurrentLocation: Bool

    static let currentLocationID = "current"

    static func currentLocation() -> SavedCity {
        SavedCity(
            id: currentLocationID,
            name: "当前位置",
            latitude: 31.23,
            longitude: 121.47,
            isCurrentLocation: true
        )
    }
}

/// 城市列表管理，持久化到 UserDefaults
@MainActor
@Observable
final class CityStore {

    private enum Keys {
        static let cities = "cities.v1"
        static let selected = "cities.selected"
    }

    private(set) var cities: [SavedCity] = []
    private(set) var selectedID: String?

    init() {
        load()
    }

    var selected: SavedCity? {
        if let selectedID, let match = cities.first(where: { $0.id == selectedID }) {
            return match
        }
        return cities.first
    }

    var selectedIndex: Int {
        guard let selected, let index = cities.firstIndex(of: selected) else { return 0 }
        return index
    }

    // MARK: - 操作

    func select(_ city: SavedCity) {
        selectedID = city.id
        UserDefaults.standard.set(city.id, forKey: Keys.selected)
    }

    func select(index: Int) {
        guard cities.indices.contains(index) else { return }
        select(cities[index])
    }

    /// 添加城市；已存在则直接选中
    func add(_ city: SavedCity) {
        if let existing = cities.first(where: { $0.id == city.id }) {
            select(existing)
            return
        }
        cities.append(city)
        save()
        select(city)
    }

    func remove(_ city: SavedCity) {
        // 当前位置不能删
        guard !city.isCurrentLocation else { return }
        cities.removeAll { $0.id == city.id }
        if selectedID == city.id {
            selectedID = cities.first?.id
        }
        save()
        UserDefaults.standard.set(selectedID, forKey: Keys.selected)
    }

    func move(from source: IndexSet, to destination: Int) {
        cities.move(fromOffsets: source, toOffset: destination)
        save()
    }

    /// 定位成功后更新「当前位置」的坐标和名字
    func updateCurrentLocation(latitude: Double, longitude: Double, name: String) {
        if let index = cities.firstIndex(where: { $0.isCurrentLocation }) {
            cities[index].latitude = latitude
            cities[index].longitude = longitude
            if name != "当前位置" {
                cities[index].name = name
            }
        } else {
            var city = SavedCity.currentLocation()
            city.latitude = latitude
            city.longitude = longitude
            city.name = name
            cities.insert(city, at: 0)
            if selectedID == nil {
                selectedID = city.id
            }
        }
        save()
    }

    /// 保证列表里至少有一个城市
    func ensureCurrentLocation() {
        guard cities.isEmpty else { return }
        cities = [SavedCity.currentLocation()]
        selectedID = SavedCity.currentLocationID
        save()
    }

    // MARK: - 持久化

    private func save() {
        guard let data = try? JSONEncoder().encode(cities) else { return }
        UserDefaults.standard.set(data, forKey: Keys.cities)
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: Keys.cities),
           let decoded = try? JSONDecoder().decode([SavedCity].self, from: data) {
            cities = decoded
        }
        selectedID = UserDefaults.standard.string(forKey: Keys.selected)
    }
}
