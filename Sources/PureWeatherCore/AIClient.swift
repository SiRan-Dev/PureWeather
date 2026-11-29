import Foundation

/// AI 对话客户端，支持 OpenAI 兼容协议和 Anthropic 协议，都是流式。
public struct AIClient: Sendable {

    public let config: AIConfig
    private let session: URLSession

    private static let sharedSession: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 120
        configuration.waitsForConnectivity = false
        return URLSession(configuration: configuration)
    }()

    public init(config: AIConfig, session: URLSession? = nil) {
        self.config = config
        self.session = session ?? Self.sharedSession
    }

    /// 流式返回增量文本。调用方逐段拼接到气泡里。
    public func stream(
        messages: [AIMessage],
        system: String?
    ) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    switch config.provider {
                    case .openAICompatible:
                        try await streamOpenAI(
                            messages: messages,
                            system: system,
                            continuation: continuation
                        )
                    case .anthropic:
                        try await streamAnthropic(
                            messages: messages,
                            system: system,
                            continuation: continuation
                        )
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    // MARK: - OpenAI 兼容

    private func streamOpenAI(
        messages: [AIMessage],
        system: String?,
        continuation: AsyncThrowingStream<String, Error>.Continuation
    ) async throws {
        guard let url = URL(string: config.baseURL + "/chat/completions") else {
            throw AIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        var payload: [[String: String]] = []
        if let system, !system.isEmpty {
            payload.append(["role": "system", "content": system])
        }
        for message in messages {
            payload.append(["role": message.role.rawValue, "content": message.content])
        }

        let body: [String: Any] = [
            "model": config.model,
            "messages": payload,
            "stream": true,
            "temperature": 0.3,
            "max_tokens": 600,
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (bytes, response) = try await session.bytes(for: request)
        try check(response)

        for try await line in bytes.lines {
            guard line.hasPrefix("data:") else { continue }
            let chunk = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
            if chunk == "[DONE]" { break }

            guard let data = chunk.data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let choices = json["choices"] as? [[String: Any]],
                  let delta = choices.first?["delta"] as? [String: Any],
                  let text = delta["content"] as? String,
                  !text.isEmpty
            else { continue }

            continuation.yield(text)
        }
    }

    // MARK: - Anthropic

    private func streamAnthropic(
        messages: [AIMessage],
        system: String?,
        continuation: AsyncThrowingStream<String, Error>.Continuation
    ) async throws {
        guard let url = URL(string: config.baseURL + "/v1/messages") else {
            throw AIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(config.apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        var body: [String: Any] = [
            "model": config.model,
            "max_tokens": 600,
            "stream": true,
            "messages": messages.map { ["role": $0.role.rawValue, "content": $0.content] },
        ]
        if let system, !system.isEmpty {
            body["system"] = system
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (bytes, response) = try await session.bytes(for: request)
        try check(response)

        for try await line in bytes.lines {
            guard line.hasPrefix("data:") else { continue }
            let chunk = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
            if chunk.isEmpty || chunk == "[DONE]" { continue }

            guard let data = chunk.data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let type = json["type"] as? String,
                  type == "content_block_delta",
                  let delta = json["delta"] as? [String: Any],
                  let text = delta["text"] as? String,
                  !text.isEmpty
            else { continue }

            continuation.yield(text)
        }
    }

    // MARK: - 工具

    private func check(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else {
            throw AIError.network("响应无效")
        }
        guard (200..<300).contains(http.statusCode) else {
            throw AIError.http(http.statusCode, "")
        }
    }
}
