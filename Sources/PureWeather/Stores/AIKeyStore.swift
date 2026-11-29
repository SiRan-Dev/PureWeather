import Foundation
import Observation
import PureWeatherCore

/// AI 服务配置。Key 存 Keychain，其余存 UserDefaults。
@MainActor
@Observable
final class AIKeyStore {

    private enum Keys {
        static let provider = "ai.provider"
        static let baseURL = "ai.baseURL"
        static let model = "ai.model"
        static let apiKeyAccount = "ai.apiKey"
    }

    var provider: AIProviderKind {
        didSet {
            UserDefaults.standard.set(provider.rawValue, forKey: Keys.provider)
        }
    }

    var baseURL: String {
        didSet { UserDefaults.standard.set(baseURL, forKey: Keys.baseURL) }
    }

    var model: String {
        didSet { UserDefaults.standard.set(model, forKey: Keys.model) }
    }

    var apiKey: String {
        didSet { Keychain.save(apiKey, account: Keys.apiKeyAccount) }
    }

    init() {
        let defaults = UserDefaults.standard
        provider = AIProviderKind(rawValue: defaults.string(forKey: Keys.provider) ?? "")
            ?? .openAICompatible
        baseURL = defaults.string(forKey: Keys.baseURL) ?? AIProviderKind.openAICompatible.defaultBaseURL
        model = defaults.string(forKey: Keys.model) ?? AIProviderKind.openAICompatible.defaultModel
        apiKey = Keychain.read(account: Keys.apiKeyAccount) ?? ""
    }

    var isConfigured: Bool {
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var config: AIConfig? {
        guard isConfigured else { return nil }
        let value = AIConfig(
            provider: provider,
            baseURL: baseURL,
            model: model,
            apiKey: apiKey
        )
        return value.isValid ? value : nil
    }

    /// 切换服务商时把地址和模型填成默认值
    func applyDefaults(for kind: AIProviderKind) {
        baseURL = kind.defaultBaseURL
        model = kind.defaultModel
    }

    func clear() {
        apiKey = ""
        baseURL = provider.defaultBaseURL
        model = provider.defaultModel
    }
}
