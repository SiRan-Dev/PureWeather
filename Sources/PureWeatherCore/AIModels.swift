import Foundation

// MARK: - 服务商

public enum AIProviderKind: String, Codable, Sendable, CaseIterable, Identifiable {
    case openAICompatible
    case anthropic

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .openAICompatible: "OpenAI 兼容"
        case .anthropic: "Anthropic"
        }
    }

    public var hint: String {
        switch self {
        case .openAICompatible: "DeepSeek、Kimi、智谱、OpenAI、OpenRouter 都用这个"
        case .anthropic: "Claude 官方接口"
        }
    }

    public var defaultBaseURL: String {
        switch self {
        case .openAICompatible: "https://api.deepseek.com/v1"
        case .anthropic: "https://api.anthropic.com"
        }
    }

    public var defaultModel: String {
        switch self {
        case .openAICompatible: "deepseek-flash"
        case .anthropic: "claude-sonnet-5-5"
        }
    }

    /// 各家的常用模型，设置页里作为参考展示
    public var modelExamples: [(provider: String, baseURL: String, model: String)] {
        switch self {
        case .openAICompatible:
            return [
                ("DeepSeek", "https://api.deepseek.com/v1", "deepseek-flash"),
                ("Kimi", "https://api.moonshot.cn/v1", "kimi-k2"),
                ("智谱", "https://open.bigmodel.cn/api/paas/v4", "glm-4.6"),
                ("OpenRouter", "https://openrouter.ai/api/v1", "任意模型 ID"),
                ("Ollama", "http://localhost:11434/v1", "本地模型名"),
            ]
        case .anthropic:
            return [
                ("Sonnet 5.5（推荐）", "https://api.anthropic.com", "claude-sonnet-5-5"),
                ("Opus 5.5", "https://api.anthropic.com", "claude-opus-5-5"),
                ("Haiku 5.5", "https://api.anthropic.com", "claude-haiku-5-5"),
            ]
        }
    }
}

// MARK: - 消息

public struct AIMessage: Identifiable, Codable, Sendable, Hashable {
    public enum Role: String, Codable, Sendable {
        case user
        case assistant
    }

    public var id: UUID
    public var role: Role
    public var content: String

    public init(id: UUID = UUID(), role: Role, content: String) {
        self.id = id
        self.role = role
        self.content = content
    }
}

// MARK: - 配置

public struct AIConfig: Sendable {
    public var provider: AIProviderKind
    public var baseURL: String
    public var model: String
    public var apiKey: String

    public init(provider: AIProviderKind, baseURL: String, model: String, apiKey: String) {
        self.provider = provider
        self.baseURL = Self.normalize(baseURL)
        self.model = model
        self.apiKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func normalize(_ raw: String) -> String {
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        while value.hasSuffix("/") { value.removeLast() }
        let lower = value.lowercased()
        if !lower.hasPrefix("http://") && !lower.hasPrefix("https://") {
            value = "https://" + value
        }
        return value
    }

    public var isValid: Bool {
        guard !apiKey.isEmpty, !model.isEmpty else { return false }
        guard let url = URL(string: baseURL), url.host() != nil else { return false }
        return true
    }
}

// MARK: - 错误

public enum AIError: Error, Sendable, LocalizedError {
    case notConfigured
    case invalidURL
    case http(Int, String)
    case decoding(String)
    case network(String)

    public var errorDescription: String? {
        switch self {
        case .notConfigured: "还没有配置 AI 服务。"
        case .invalidURL: "接口地址格式不对。"
        case .http(let code, let message):
            message.isEmpty ? "服务返回了 \(code)。" : "服务返回 \(code)：\(message)"
        case .decoding: "返回的数据看不懂。"
        case .network(let message): "网络请求失败：\(message)"
        }
    }

    public var suggestion: String {
        switch self {
        case .notConfigured: "去「设置 → AI 助手」填一下接口地址和 Key。"
        case .invalidURL: "地址形如 https://api.deepseek.com/v1，不要带 /chat/completions。"
        case .http(401, _), .http(403, _): "检查 API Key 是否正确、有没有余额。"
        case .http(404, _): "检查接口地址和模型名。"
        case .http(429, _): "请求太频繁，或者额度用完了。"
        case .http(let code, _) where code >= 500: "服务端出问题了，稍后再试。"
        case .http: "稍后再试。"
        case .decoding: "可能是接口格式变了。"
        case .network: "检查网络连接。"
        }
    }
}
