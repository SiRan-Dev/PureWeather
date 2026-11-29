import Foundation

// MARK: - 认证抽象

/// 和风支持两种认证：API Key（简单，但 2027 起每天限 1000 次）和 JWT（不限额）。
/// 用协议抽象，Core 不依赖 CryptoKit，签名逻辑由 App 注入。
public protocol QWeatherAuthProvider: Sendable {
    func authorizationHeaders() async throws -> [String: String]
}

// MARK: - API Key

public struct QWeatherAPIKeyAuth: QWeatherAuthProvider {
    public let key: String

    public init(key: String) {
        self.key = key.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public func authorizationHeaders() async throws -> [String: String] {
        ["X-QW-Api-Key": key]
    }
}

// MARK: - JWT

/// 和风的 JWT 认证。
///
/// 规范：Header `{alg: EdDSA, kid: <凭据ID>}`，
/// Payload `{iss: <开发者ID>, sub: <项目ID>, iat, exp}`，
/// 用 Ed25519 私钥对 `base64url(header).base64url(payload)` 签名。
///
/// 签名器由调用方注入，这样 Core 不依赖 CryptoKit，Linux 上也能编译测试。
public struct QWeatherJWTAuth: QWeatherAuthProvider {

    public let keyID: String
    public let issuer: String
    public let projectID: String
    /// Token 有效期，和风允许最长 24 小时
    public let lifetime: TimeInterval

    private let signer: @Sendable (Data) throws -> Data

    public init(
        keyID: String,
        issuer: String,
        projectID: String,
        lifetime: TimeInterval = 900,
        signer: @escaping @Sendable (Data) throws -> Data
    ) {
        self.keyID = keyID.trimmingCharacters(in: .whitespacesAndNewlines)
        self.issuer = issuer.trimmingCharacters(in: .whitespacesAndNewlines)
        self.projectID = projectID.trimmingCharacters(in: .whitespacesAndNewlines)
        self.lifetime = lifetime
        self.signer = signer
    }

    public func authorizationHeaders() async throws -> [String: String] {
        ["Authorization": "Bearer \(try makeToken())"]
    }

    /// 生成 JWT，便于单测
    public func makeToken(now: Date = .now) throws -> String {
        let issuedAt = Int(now.timeIntervalSince1970) - 30
        let expiresAt = Int(now.timeIntervalSince1970) + Int(lifetime)

        let header: [String: String] = ["alg": "EdDSA", "kid": keyID]
        let payload: [String: Any] = [
            "iss": issuer,
            "sub": projectID,
            "iat": issuedAt,
            "exp": expiresAt,
        ]

        let headerData = try JSONSerialization.data(withJSONObject: header, options: [.sortedKeys])
        let payloadData = try JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])

        let signingInput = "\(Self.base64URL(headerData)).\(Self.base64URL(payloadData))"
        let signature = try signer(Data(signingInput.utf8))

        return "\(signingInput).\(Self.base64URL(signature))"
    }

    static func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
