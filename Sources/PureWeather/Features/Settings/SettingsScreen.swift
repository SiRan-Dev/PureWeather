import SwiftUI
import UIKit
import PureWeatherCore

/// 数据源配置页：支持 API Key 和 JWT 两种认证
struct SettingsScreen: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(JWTKeyStore.self) private var jwtKeys
    @Environment(AIKeyStore.self) private var aiKeys

    /// 显式传入，不依赖 sheet 的环境继承
    let weather: WeatherStore
    /// 关闭回调（作为覆盖层呈现时用）
    let onClose: () -> Void

    @State private var testState: TestState = .idle
    @State private var copiedHint = false
    @State private var bundleCopied = false
    @State private var cacheCleared = false

    private enum TestState: Equatable {
        case idle
        case testing
        case ok(String)
        case failed(String)
    }

    var body: some View {
        @Bindable var settings = settings

        NavigationStack {
            Form {
                hostSection(settings: $settings)
                authSection(settings: $settings)
                aiSection
                bundleSection
                testSection
                resetSection
            }
            .navigationTitle("数据源")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        onClose()
                    }
                }
            }
        }
    }

    // MARK: - Host

    private func hostSection(settings: Bindable<SettingsStore>) -> some View {
        Section {
            TextField("abcxyz.qweatherapi.com", text: settings.host)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
        } header: {
            Text("和风天气")
        } footer: {
            Text("Host 在控制台「项目管理」里，形如 abcxyz.qweatherapi.com。公共域名 api.qweather.com 已停用。")
        }
    }

    // MARK: - 认证

    @ViewBuilder
    private func authSection(settings: Bindable<SettingsStore>) -> some View {
        Section {
            Picker("认证方式", selection: settings.authMode) {
                ForEach(SettingsStore.AuthMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
        } footer: {
            Text(settings.wrappedValue.authMode == .jwt
                 ? "JWT 不限制每日请求数，推荐长期使用。"
                 : "从 2027 年 1 月起，API Key 每天的请求数会被限制到 1000 次。")
        }

        if settings.wrappedValue.authMode == .apiKey {
            Section("API Key") {
                SecureField("粘贴 Key", text: settings.apiKey)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
        } else {
            jwtSections(settings: settings)
        }
    }

    @ViewBuilder
    private func jwtSections(settings: Bindable<SettingsStore>) -> some View {
        Section {
            TextField("Key ID（kid）", text: settings.jwtKeyID)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            TextField("Developer ID（iss）", text: settings.jwtIssuer)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            TextField("Project ID（sub）", text: settings.jwtProjectID)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        } header: {
            Text("JWT 凭据")
        } footer: {
            VStack(alignment: .leading, spacing: 8) {
                Text("kid 在创建凭据后显示；iss 是开发者 ID（Q 开头 10 位），在控制台「设置」里；sub 是项目 ID，在「项目管理」里。")
                Text("⚠️ 创建凭据时选「指定 API」，不要选「启用全部」。热带气旋、海洋、太阳辐照不提供免费额度，勾选后每一次请求都会扣费。")
                    .foregroundStyle(.orange)
            }
        }

        Section {
            if let pem = jwtKeys.publicKeyPEM {
                Text(pem)
                    .font(.system(size: 11, design: .monospaced))
                    .textSelection(.enabled)

                Button {
                    UIPasteboard.general.string = pem
                    copiedHint = true
                    Task {
                        try? await Task.sleep(for: .seconds(2))
                        copiedHint = false
                    }
                } label: {
                    Label(copiedHint ? "已复制" : "复制公钥", systemImage: copiedHint ? "checkmark" : "doc.on.doc")
                }

                Button("重新生成密钥对", role: .destructive) {
                    jwtKeys.generate()
                }
            } else {
                Button("生成密钥对") {
                    jwtKeys.generate()
                }
            }
        } header: {
            Text("本机密钥")
        } footer: {
            Text("私钥在设备上生成并保存在系统钥匙串，不会离开手机。把上面的公钥整段粘贴到和风控制台的凭据页面即可。重新生成会让旧公钥失效。")
        }
    }

    // MARK: - AI 助手

    private var aiSection: some View {
        Section {
            NavigationLink {
                AIConfigScreen()
            } label: {
                HStack {
                    Label("AI 助手", systemImage: "sparkles")
                    Spacer()
                    Text(aiKeys.isConfigured ? "已配置" : "未配置")
                        .font(.footnote)
                        .foregroundStyle(aiKeys.isConfigured ? .green : .secondary)
                }
            }
        } footer: {
            Text("配置后可以在天气助手页提问，会结合当前天气回答。不配置也能用，主页的建议是本地规则生成的。")
        }
    }

    // MARK: - 应用限制

    private var bundleSection: some View {
        Section {
            HStack(spacing: 8) {
                Text(Bundle.main.bundleIdentifier ?? "未知")
                    .font(.system(size: 12, design: .monospaced))
                    .textSelection(.enabled)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Spacer(minLength: 0)

                Button {
                    guard let id = Bundle.main.bundleIdentifier else { return }
                    UIPasteboard.general.string = id
                    bundleCopied = true
                    Task {
                        try? await Task.sleep(for: .seconds(2))
                        bundleCopied = false
                    }
                } label: {
                    Image(systemName: bundleCopied ? "checkmark" : "doc.on.doc")
                }
                .buttonStyle(.borderless)
            }
        } header: {
            Text("App 的 Bundle ID")
        } footer: {
            Text("在和风控制台凭据页的「应用限制」里选「iOS 应用」，把上面这串填进去。请求时 App 会自动带上 X-iOS-Bundle-Id，没填的话会被拒绝。")
        }
    }

    // MARK: - 测试

    private var testSection: some View {
        Section {
            Button {
                Task { await test() }
            } label: {
                HStack {
                    Text("测试连接")
                    Spacer()
                    switch testState {
                    case .idle:
                        EmptyView()
                    case .testing:
                        ProgressView()
                    case .ok:
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    case .failed:
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.red)
                    }
                }
            }
            .disabled(testState == .testing)

            switch testState {
            case .ok(let message):
                Text(message).font(.footnote).foregroundStyle(.green)
            case .failed(let message):
                Text(message).font(.footnote).foregroundStyle(.red)
            default:
                EmptyView()
            }
        }
    }

    // MARK: - 重置

    private var resetSection: some View {
        Section {
            LabeledContent("缓存键", value: weather.lastCacheKey ?? "—")
            LabeledContent("是否命中", value: weather.lastCacheHit ? "是" : "否")
            if let age = weather.lastCacheAge {
                LabeledContent("缓存年龄", value: "\(Int(age)) 秒")
            }

            Button(cacheCleared ? "已清除" : "清除天气缓存") {
                weather.clearCache()
                cacheCleared = true
                Task {
                    try? await Task.sleep(for: .seconds(2))
                    cacheCleared = false
                }
            }

            Button("清除配置", role: .destructive) {
                settings.clear()
                jwtKeys.clear()
                testState = .idle
            }
        } header: {
            Text("缓存")
        } footer: {
            Text("清除缓存不会影响你的 API 配置，下次打开会重新请求。")
        }
    }

    // MARK: - 动作

    private func test() async {
        guard let config = settings.makeConfig(jwtKeyStore: jwtKeys) else {
            testState = .failed(Self.missingHint(settings: settings, jwtKeys: jwtKeys))
            return
        }

        testState = .testing

        do {
            let client = QWeatherClient(config: config)
            let result = try await client.ping()
            let text = result.condition?.text ?? "—"
            let temp = result.temperature.map { "\(Int($0.value.rounded()))°" } ?? "—"
            testState = .ok("连接成功：北京当前 \(text) \(temp)")
        } catch let error as QWeatherError {
            testState = .failed(error.errorDescription ?? "连接失败")
        } catch {
            testState = .failed(error.localizedDescription)
        }
    }

    /// 明确告诉用户缺哪一项，而不是笼统的「配置不完整」
    private static func missingHint(settings: SettingsStore, jwtKeys: JWTKeyStore) -> String {
        var missing: [String] = []

        if settings.host.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            missing.append("API Host")
        }

        switch settings.authMode {
        case .apiKey:
            if settings.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                missing.append("API Key")
            }
        case .jwt:
            if settings.jwtKeyID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                missing.append("Key ID")
            }
            if settings.jwtIssuer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                missing.append("Developer ID")
            }
            if settings.jwtProjectID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                missing.append("Project ID")
            }
            if !jwtKeys.hasKey {
                missing.append("密钥对")
            }
        }

        return missing.isEmpty ? "配置不完整" : "还缺：\(missing.joined(separator: "、"))"
    }
}
