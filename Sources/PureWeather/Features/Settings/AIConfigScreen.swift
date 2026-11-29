import SwiftUI
import PureWeatherCore

/// AI 服务配置
struct AIConfigScreen: View {
    @Environment(AIKeyStore.self) private var aiKeys

    var body: some View {
        @Bindable var aiKeys = aiKeys

        Form {
            Section {
                Picker("服务商", selection: $aiKeys.provider) {
                    ForEach(AIProviderKind.allCases) { kind in
                        Text(kind.title).tag(kind)
                    }
                }
                .onChange(of: aiKeys.provider) { _, newValue in
                    aiKeys.applyDefaults(for: newValue)
                }
            } footer: {
                Text(aiKeys.provider.hint)
            }

            Section {
                TextField(aiKeys.provider.defaultBaseURL, text: $aiKeys.baseURL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)

                TextField(aiKeys.provider.defaultModel, text: $aiKeys.model)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                SecureField("API Key", text: $aiKeys.apiKey)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            } header: {
                Text("接口")
            } footer: {
                Text("地址填到 /v1 为止，不要带 /chat/completions。Key 存在系统钥匙串里，不会上传。")
            }

            if isDeprecatedModel {
                Section {
                    Label(
                        "这个模型名已经停用，请换成列表里的新名字。",
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .font(.footnote)
                    .foregroundStyle(.orange)
                }
            }

            Section {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(aiKeys.provider.modelExamples, id: \.provider) { item in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.provider)
                                .font(.footnote.weight(.semibold))
                            Text(item.baseURL)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(.secondary)
                            Text(item.model)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } header: {
                Text("常用配置")
            } footer: {
                Text("模型名以服务商控制台为准，随时可能更新。")
            }
        }
        .navigationTitle("AI 助手")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var isDeprecatedModel: Bool {
        let name = aiKeys.model.lowercased()
        return name == "deepseek-chat"
            || name == "deepseek-reasoner"
            || name == "claude-sonnet-4-5"
            || name == "claude-opus-4-5"
    }
}
