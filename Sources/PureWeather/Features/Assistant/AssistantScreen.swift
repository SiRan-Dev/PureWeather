import SwiftUI
import PureWeatherCore

/// AI 天气助手对话页
struct AssistantScreen: View {
    @Environment(AssistantStore.self) private var assistant
    @Environment(AIKeyStore.self) private var aiKeys
    @Environment(\.dismiss) private var dismiss

    /// 当前城市的天气，用于注入上下文
    let context: WeatherBundle?

    @State private var input = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                WeatherBackground(
                    condition: context?.current.condition ?? .partlyCloudy,
                    isDay: context?.current.isDay ?? true
                )

                VStack(spacing: 0) {
                    conversation
                    inputBar
                }
            }
            .navigationTitle("天气助手")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - 对话

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    if assistant.messages.isEmpty {
                        emptyState
                    }

                    ForEach(assistant.messages) { message in
                        bubble(message)
                            .id(message.id)
                    }

                    if let message = assistant.errorMessage {
                        errorCard(message)
                    }

                    Color.clear
                        .frame(height: 1)
                        .id("bottom")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .scrollIndicators(.hidden)
            .onChange(of: assistant.messages.last?.content) { _, _ in
                withAnimation(.easeOut(duration: 0.15)) {
                    proxy.scrollTo("bottom", anchor: .bottom)
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            Image(systemName: "sparkles")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(.white.opacity(0.75))

            Text("问我今天穿什么、要不要带伞")
                .font(.system(size: 15))
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)

            HStack(spacing: 8) {
                ForEach(PromptBuilder.Preset.allCases) { preset in
                    Button {
                        send(preset.prompt)
                    } label: {
                        GlassChip {
                            HStack(spacing: 5) {
                                Image(systemName: preset.icon)
                                    .font(.system(size: 12, weight: .semibold))
                                Text(preset.title)
                                    .font(.system(size: 14, weight: .medium))
                            }
                            .foregroundStyle(.white)
                        }
                    }
                    .buttonStyle(GlassPressStyle())
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 70)
    }

    private func bubble(_ message: AIMessage) -> some View {
        HStack(alignment: .bottom, spacing: 0) {
            if message.role == .user {
                Spacer(minLength: 44)
            }

            Text(message.content.isEmpty ? "…" : message.content)
                .font(.system(size: 16))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .glassEffect(
                    .regular.tint(message.role == .user ? .white.opacity(0.10) : nil),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
                .textSelection(.enabled)

            if message.role == .assistant {
                Spacer(minLength: 44)
            }
        }
    }

    private func errorCard(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(message)
                .font(.system(size: 14, weight: .medium))
            if let hint = assistant.errorHint {
                Text(hint)
                    .font(.system(size: 12))
                    .opacity(0.75)
            }
        }
        .foregroundStyle(.white)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular.tint(.red.opacity(0.25)), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - 输入栏

    private var inputBar: some View {
        HStack(spacing: 10) {
            TextField("问点什么…", text: $input, axis: .vertical)
                .lineLimit(1...4)
                .textFieldStyle(.plain)
                .foregroundStyle(.white)
                .focused($focused)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .glassEffect(.regular, in: Capsule())

            Button {
                if assistant.isStreaming {
                    assistant.stop()
                } else {
                    send(input)
                }
            } label: {
                Image(systemName: assistant.isStreaming ? "stop.fill" : "arrow.up")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
            }
            .buttonStyle(.plain)
            .contentShape(Circle())
            .glassEffect(.regular.interactive(), in: Circle())
            .disabled(input.trimmingCharacters(in: .whitespaces).isEmpty && !assistant.isStreaming)
            .opacity(input.trimmingCharacters(in: .whitespaces).isEmpty && !assistant.isStreaming ? 0.5 : 1)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 8)
    }

    // MARK: - 动作

    private func send(_ text: String) {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }

        input = ""
        focused = false

        let config = aiKeys.config
        let weatherContext = context

        Task {
            await assistant.send(value, context: weatherContext, config: config)
        }
    }
}
