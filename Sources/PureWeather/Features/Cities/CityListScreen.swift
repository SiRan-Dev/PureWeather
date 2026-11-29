import SwiftUI
import PureWeatherCore

/// 城市列表：切换、排序、删除
struct CityListScreen: View {
    @Environment(CityStore.self) private var cityStore
    @Environment(\.dismiss) private var dismiss

    @State private var showSearch = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(cityStore.cities) { city in
                    Button {
                        cityStore.select(city)
                        dismiss()
                    } label: {
                        row(city)
                    }
                }
                .onDelete(perform: delete)
                .onMove(perform: move)
            }
            .listStyle(.insetGrouped)
            .navigationTitle("城市")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    EditButton()
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSearch = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showSearch) {
                CitySearchScreen()
                    .environment(cityStore)
            }
        }
    }

    private func row(_ city: SavedCity) -> some View {
        HStack(spacing: 10) {
            Image(systemName: city.isCurrentLocation ? "location.fill" : "building.2")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
                .frame(width: 20)

            Text(city.name)
                .font(.system(size: 16))
                .foregroundStyle(.primary)

            Spacer()

            if city.id == cityStore.selected?.id {
                Image(systemName: "checkmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.tint)
            }
        }
        .contentShape(Rectangle())
    }

    private func delete(_ offsets: IndexSet) {
        for index in offsets {
            cityStore.remove(cityStore.cities[index])
        }
    }

    private func move(_ source: IndexSet, _ destination: Int) {
        cityStore.move(from: source, to: destination)
    }
}
