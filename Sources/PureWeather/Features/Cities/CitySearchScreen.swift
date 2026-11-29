import SwiftUI
import PureWeatherCore

/// 搜索并添加城市
struct CitySearchScreen: View {
    @Environment(CityStore.self) private var cityStore
    @Environment(SettingsStore.self) private var settings
    @Environment(JWTKeyStore.self) private var jwtKeys
    @Environment(\.dismiss) private var dismiss

    @State private var query = ""
    @State private var results: [QGeoLocation] = []
    @State private var isSearching = false
    @State private var message: String?

    var body: some View {
        NavigationStack {
            List {
                if let message {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                ForEach(results, id: \.id) { location in
                    Button {
                        add(location)
                    } label: {
                        row(location)
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("添加城市")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, prompt: "输入城市名，例如 杭州")
            .onSubmit(of: .search) {
                Task { await search() }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isSearching {
                        ProgressView()
                    } else {
                        Button("搜索") {
                            Task { await search() }
                        }
                        .disabled(query.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
            }
        }
    }

    private func row(_ location: QGeoLocation) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(displayName(location))
                    .font(.system(size: 16))
                    .foregroundStyle(.primary)

                if let subtitle = subtitle(location) {
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Image(systemName: "plus.circle")
                .foregroundStyle(.secondary)
        }
        .contentShape(Rectangle())
    }

    private func displayName(_ location: QGeoLocation) -> String {
        if let id = location.id, let full = DistrictNames.fullName(forLocationID: id) {
            return full
        }
        return location.name ?? "未知"
    }

    private func subtitle(_ location: QGeoLocation) -> String? {
        var parts: [String] = []
        if let adm2 = location.adm2, !adm2.isEmpty { parts.append(adm2) }
        if let adm1 = location.adm1, !adm1.isEmpty, adm1 != location.adm2 {
            parts.append(adm1)
        }
        if let country = location.country, country != "中国", !country.isEmpty {
            parts.append(country)
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func search() async {
        let value = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }

        guard let config = settings.makeConfig(jwtKeyStore: jwtKeys) else {
            message = "先配置和风的 API Host 和凭据"
            return
        }

        isSearching = true
        message = nil

        do {
            let client = QWeatherClient(config: config)
            let response = try await client.searchCities(query: value)
            results = response.location ?? []
            if results.isEmpty {
                message = "没找到「\(value)」，换个说法试试"
            }
        } catch let error as QWeatherError {
            message = error.errorDescription ?? "搜索失败"
        } catch {
            message = error.localizedDescription
        }

        isSearching = false
    }

    private func add(_ location: QGeoLocation) {
        guard let id = location.id,
              let name = location.name,
              let latitude = Double(location.lat ?? ""),
              let longitude = Double(location.lon ?? "")
        else { return }

        let city = SavedCity(
            id: id,
            name: displayName(location),
            latitude: latitude,
            longitude: longitude,
            isCurrentLocation: false
        )

        _ = name
        cityStore.add(city)
        dismiss()
    }
}
