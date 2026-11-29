import Foundation
import Observation
import PureWeatherCore

/// 对话状态
@MainActor
@Observable
final class AssistantStore {

    private(set) var messages: [AIMessage] = []
    private(set) var isStreaming = false
    private(set) var errorMessage: String?

    private var streamTask: Task<Void, Never>?

    var canSend: Bool { !isStreaming }

    // MARK: - 发送

    func send(_ text: String, context: WeatherBundle?, config: AIConfig?) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isStreaming else { return }

        guard let config, config.isValid else {
            errorMessage = "还没有配置 AI 服务，去设置里填一下。"
            return
        }

        errorMessage = nil

        messages.append(AIMessage(role: .user, content: trimmed))
        messages.append(AIMessage(role: .assistant, content: ""))

        isStreaming = true

        let history = Array(messages.dropLast())
        let system = context.map { PromptBuilder.systemPrompt(for: $0) }
        let client = AIClient(config: config)

        var accumulated = ""

        do {
            for try await chunk in client.stream(messages: history, system: system) {
                accumulated += chunk
                setLastContent(accumulated)
            }
        } catch let error as AIError {
            errorMessage = error.errorDescription ?? "生成失败"
            errorHint = error.suggestion
        } catch {
            if !Task.isCancelled {
                errorMessage = error.localizedDescription
                errorHint = "稍后再试。"
            }
        }

        setLastContent(accumulated)
        isStreaming = false
    }

    private(set) var errorHint: String?

    func stop() {
        streamTask?.cancel()
        isStreaming = false
    }

    func clear() {
        messages.removeAll()
        errorMessage = nil
        errorHint = nil
    }

    // MARK: - 内部

    private func setLastContent(_ text: String) {
        guard let last = messages.indices.last else { return }
        messages[last].content = text
    }
}
