import SwiftUI
import PureWeatherCore

struct ContentView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(JWTKeyStore.self) private var jwtKeys
    @Environment(LocationService.self) private var location
    @Environment(WeatherStore.self) private var weather
    @Environment(AIKeyStore.self) private var aiKeys
    @Environment(AssistantStore.self) private var assistant
    @Environment(CityStore.self) private var cityStore

    @State private var showSettings = false
    @State private var showAssistant = false
    @State private var showCities = false
    @State private var selectedCityID: String?

    var body: some View {
        ZStack(alignment: .bottom) {
            if cityStore.cities.isEmpty {
                ZStack {
                    WeatherBackground(condition: .partlyCloudy, isDay: true)
                    placeholder(for: nil)
                }
            } else {
                pager
            }

            bottomBar
                .zIndex(100)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showSettings, onDismiss: {
            Task { await reload(force: true) }
        }) {
            SettingsScreen(weather: weather) {
                showSettings = false
            }
            .environment(aiKeys)
        }
        .sheet(isPresented: $showAssistant) {
            AssistantScreen(context: currentBundle)
                .environment(aiKeys)
                .environment(assistant)
        }
        .sheet(isPresented: $showCities) {
            CityListScreen()
                .environment(cityStore)
        }
        .task {
            cityStore.ensureCurrentLocation()
            if selectedCityID == nil {
                selectedCityID = cityStore.selected?.id
            }
            weather.configure(settings.makeConfig(jwtKeyStore: jwtKeys))
            location.request()
        }
        .onChange(of: location.state) { _, newState in
            if case .authorized(let latitude, let longitude) = newState {
                Task { await handleLocation(latitude: latitude, longitude: longitude) }
            }
        }
        .onChange(of: selectedCityID) { _, newValue in
            guard let newValue,
                  let city = cityStore.cities.first(where: { $0.id == newValue })
            else { return }
            if cityStore.selected?.id != newValue {
                cityStore.select(city)
            }
        }
        .onChange(of: cityStore.selected?.id) { _, newValue in
            if let newValue, selectedCityID != newValue {
                selectedCityID = newValue
            }
        }
    }

    private var currentBundle: WeatherBundle? {
        guard let city = cityStore.selected else { return nil }
        return weather.bundle(for: city.id)
    }

    // MARK: - 横向分页

    private var pager: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(cityStore.cities) { city in
                    cityPage(city)
                        .containerRelativeFrame(.horizontal)
                        .id(city.id)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollIndicators(.hidden)
        .scrollPosition(id: $selectedCityID)
        .scrollClipDisabled()
    }

    // MARK: - 单个城市的页面

    private func cityPage(_ city: SavedCity) -> some View {
        let bundle = weather.bundle(for: city.id)

        return ZStack {
            WeatherBackground(
                condition: bundle?.current.condition ?? .partlyCloudy,
                isDay: bundle?.current.isDay ?? true
            )

            if let bundle {
                weatherContent(bundle)
            } else {
                placeholder(for: city)
            }
        }
        .task(id: city.id) {
            await load(city)
        }
    }

    // MARK: - 天气页

    private func weatherContent(_ bundle: WeatherBundle) -> some View {
        let advice = LocalAdvisor.advice(for: bundle)

        return ScrollView {
            VStack(spacing: Theme.cardSpacing) {
                HeroHeader(bundle: bundle)

                if let firstAlert = bundle.alerts.first {
                    AlertBanner(alert: firstAlert, extraCount: bundle.alerts.count - 1)
                }

                AISummaryBar(
                    headline: advice.headline,
                    advice: advice.advice,
                    conditionSymbol: bundle.current.condition.symbol(isDay: bundle.current.isDay)
                )

                SectionHeader(title: "现在")
                if let minutely = bundle.minutely {
                    MinuteRainCard(minute: minutely)
                }
                HourlyStrip(hours: bundle.hourly, isDay: bundle.current.isDay)

                SectionHeader(title: "今天")
                OutfitCard(current: bundle.current)

                SectionHeader(title: "未来")
                DailyCard(
                    days: bundle.daily,
                    isDay: bundle.current.isDay,
                    currentTemperature: bundle.current.temperature
                )

                SectionHeader(title: "环境")
                MetricGrid(current: bundle.current, airQuality: bundle.airQuality)

                footer(bundle)
            }
            .padding(.horizontal, Theme.pageMargin)
            .padding(.top, 4)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.bottom, 90, for: .scrollContent)
        .refreshable {
            await reload(force: true)
        }
    }

    // MARK: - 占位 / 错误

    private func placeholder(for city: SavedCity?) -> some View {
        let phase = city.map { weather.phase(for: $0.id) } ?? .idle

        return VStack(spacing: 16) {
            switch phase {
            case .loading:
                ProgressView()
                    .controlSize(.large)
                    .tint(.white)
                Text("正在获取天气…")
                    .font(.system(size: 16))

            case .failed(let message, let suggestion):
                Image(systemName: "cloud.slash")
                    .font(.system(size: 46, weight: .light))
                Text(message)
                    .font(.system(size: 17, weight: .medium))
                    .multilineTextAlignment(.center)
                Text(suggestion)
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.65))
                    .multilineTextAlignment(.center)
                Button {
                    showSettings = true
                } label: {
                    GlassChip {
                        Text("去设置")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.white)
                    }
                }
                .buttonStyle(GlassPressStyle())
                .padding(.top, 4)

            default:
                Image(systemName: "cloud.sun")
                    .font(.system(size: 46, weight: .light))

                if settings.isConfigured {
                    Text("暂时没有天气数据")
                        .font(.system(size: 17, weight: .medium))
                    Text("下拉刷新，或者检查一下网络。")
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.65))
                        .multilineTextAlignment(.center)
                } else {
                    Text("还没有配置数据源")
                        .font(.system(size: 17, weight: .medium))
                    Text("填入和风天气的 API Host 和凭据就能看到真实天气。")
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.65))
                        .multilineTextAlignment(.center)
                    Button {
                        showSettings = true
                    } label: {
                        GlassChip {
                            Text("去设置")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(.white)
                        }
                    }
                    .buttonStyle(GlassPressStyle())
                    .padding(.top, 4)
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 40)
        .padding(.bottom, 110)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - 底部工具栏

    private var bottomBar: some View {
        HStack {
            circleButton(icon: "bubble.left.and.text.bubble.right") {
                showAssistant = true
            }

            Spacer()

            cityIndicator

            Spacer()

            circleButton(icon: "gearshape.fill") {
                showSettings = true
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 22)
        .padding(.bottom, 6)
    }

    /// 真实城市数量，点击打开城市列表
    private var cityIndicator: some View {
        Button {
            showCities = true
        } label: {
            HStack(spacing: 7) {
                ForEach(cityStore.cities.indices, id: \.self) { index in
                    Circle()
                        .fill(.white.opacity(index == cityStore.selectedIndex ? 0.95 : 0.32))
                        .frame(width: 7, height: 7)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 11)
        }
        .buttonStyle(.plain)
        .contentShape(Capsule())
        .glassEffect(.regular.interactive(), in: Capsule())
    }

    private func circleButton(icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
        }
        .buttonStyle(.plain)
        .contentShape(Circle())
        .glassEffect(.regular.interactive(), in: Circle())
    }

    // MARK: - 页脚

    private func footer(_ bundle: WeatherBundle) -> some View {
        VStack(spacing: 5) {
            Rectangle()
                .fill(.white.opacity(0.18))
                .frame(height: 0.5)
                .padding(.horizontal, 4)

            Text("数据来源：和风天气 · \(bundle.fetchedAt.formatted(.dateTime.hour().minute().locale(AppLocale.current))) 更新")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.6))

            Text("PureWeather 0.1 · 无内购 无广告 开源")
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.45))
        }
        .padding(.top, 14)
        .padding(.bottom, 8)
    }

    // MARK: - 加载

    private func reload(force: Bool = false) async {
        guard let city = cityStore.selected else { return }
        await load(city, force: force)
    }

    private func load(_ city: SavedCity, force: Bool = false) async {
        weather.configure(settings.makeConfig(jwtKeyStore: jwtKeys))
        await weather.refresh(
            cityID: city.id,
            latitude: city.latitude,
            longitude: city.longitude,
            cityName: city.name,
            force: force
        )
    }

    /// 定位成功后：转换坐标、反查地名、更新「当前位置」
    private func handleLocation(latitude: Double, longitude: Double) async {
        let converted = CoordinateTransform.wgs84ToGCJ02(
            latitude: latitude,
            longitude: longitude
        )

        var name = "当前位置"
        if let config = settings.makeConfig(jwtKeyStore: jwtKeys) {
            let client = QWeatherClient(config: config)
            if let geo = try? await client.lookupCity(
                latitude: converted.latitude,
                longitude: converted.longitude
            ),
               let place = geo.location?.first {
                name = DistrictNames.fullName(forLocationID: place.id)
                    ?? place.name
                    ?? "当前位置"
            }
        }

        cityStore.updateCurrentLocation(
            latitude: converted.latitude,
            longitude: converted.longitude,
            name: name
        )

        if let current = cityStore.cities.first(where: { $0.isCurrentLocation }) {
            await load(current, force: true)
        }
    }
}
