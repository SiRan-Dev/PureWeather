import SwiftUI
import PureWeatherCore

@main
struct PureWeatherApp: App {
    @State private var settings = SettingsStore()
    @State private var jwtKeys = JWTKeyStore()
    @State private var location = LocationService()
    @State private var weather = WeatherStore()
    @State private var aiKeys = AIKeyStore()
    @State private var assistant = AssistantStore()
    @State private var cityStore = CityStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(settings)
                .environment(jwtKeys)
                .environment(location)
                .environment(weather)
                .environment(aiKeys)
                .environment(assistant)
                .environment(cityStore)
        }
    }
}
