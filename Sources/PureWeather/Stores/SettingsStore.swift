import Foundation
import Observation
import PureWeatherCore

/// 用户配置：和风天气的 Host 与凭据。
/// Host 和 ID 类信息放 UserDefaults；Key / 私钥放 Keychain。
@MainActor
@Observable
final class SettingsStore {

    enum AuthMode: String, CaseIterable, Identifiable {
        case apiKey
        case jwt

        var id: String { rawValue }

        var title: String {
            switch self {
            case .apiKey: "API Key"
            case .jwt: "JWT"
            }
        }
    }

    private enum Keys {
        static let host = "qweather.host"
        static let authMode = "qweather.authMode"
        static let apiKeyAccount = "qweather.apiKey"
        static let jwtKeyID = "qweather.jwt.keyID"
        static let jwtIssuer = "qweather.jwt.issuer"
        static let jwtProjectID = "qweather.jwt.projectID"
    }

    var authMode: AuthMode {
        didSet { UserDefaults.standard.set(authMode.rawValue, forKey: Keys.authMode) }
    }

    var host: String {
        didSet { UserDefaults.standard.set(host, forKey: Keys.host) }
    }

    var apiKey: String {
        didSet { Keychain.save(apiKey, account: Keys.apiKeyAccount) }
    }

    /// 凭据 ID，控制台创建 JWT 凭据后显示
    var jwtKeyID: String {
        didSet { UserDefaults.standard.set(jwtKeyID, forKey: Keys.jwtKeyID) }
    }

    /// 开发者 ID，Q 开头的 10 位，在控制台「设置」里
    var jwtIssuer: String {
        didSet { UserDefaults.standard.set(jwtIssuer, forKey: Keys.jwtIssuer) }
    }

    /// 项目 ID，在控制台「项目管理」里
    var jwtProjectID: String {
        didSet { UserDefaults.standard.set(jwtProjectID, forKey: Keys.jwtProjectID) }
    }

    init() {
        let defaults = UserDefaults.standard

        authMode = AuthMode(rawValue: defaults.string(forKey: Keys.authMode) ?? "") ?? .apiKey
        host = defaults.string(forKey: Keys.host) ?? ""
        apiKey = Keychain.read(account: Keys.apiKeyAccount) ?? ""
        jwtKeyID = defaults.string(forKey: Keys.jwtKeyID) ?? ""
        jwtIssuer = defaults.string(forKey: Keys.jwtIssuer) ?? ""
        jwtProjectID = defaults.string(forKey: Keys.jwtProjectID) ?? ""
    }

    private var trimmedHost: String {
        host.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isConfigured: Bool {
        guard !trimmedHost.isEmpty else { return false }
        switch authMode {
        case .apiKey:
            return !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .jwt:
            return !jwtKeyID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && !jwtIssuer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && !jwtProjectID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    /// 只处理字符串层面；私钥是否存在由调用方检查
    func makeConfig(jwtKeyStore: JWTKeyStore) -> QWeatherConfig? {
        guard isConfigured else { return nil }

        let bundleID = Bundle.main.bundleIdentifier

        switch authMode {
        case .apiKey:
            return QWeatherConfig(
                host: trimmedHost,
                auth: QWeatherAPIKeyAuth(key: apiKey),
                bundleID: bundleID
            )
        case .jwt:
            guard let auth = jwtKeyStore.makeAuth(
                keyID: jwtKeyID,
                issuer: jwtIssuer,
                projectID: jwtProjectID
            ) else {
                return nil
            }
            return QWeatherConfig(host: trimmedHost, auth: auth, bundleID: bundleID)
        }
    }

    func clear() {
        host = ""
        apiKey = ""
        jwtKeyID = ""
        jwtIssuer = ""
        jwtProjectID = ""
    }
}
