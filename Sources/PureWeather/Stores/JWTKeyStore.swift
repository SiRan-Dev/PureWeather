import Foundation
import CryptoKit
import Observation
import PureWeatherCore

/// JWT 私钥管理。
///
/// 私钥在设备上生成，只存 Keychain，永不出设备。
/// 用户需要做的只是把公钥复制到和风控制台。
@MainActor
@Observable
final class JWTKeyStore {

    private enum Account {
        static let privateKey = "qweather.jwt.privateKey"
    }

    enum KeyError: Error, LocalizedError {
        case invalidLength
        case invalidPEM

        var errorDescription: String? {
            switch self {
            case .invalidLength: "私钥格式不对，Ed25519 私钥应该是 32 字节。"
            case .invalidPEM: "看不懂这段 PEM，检查是不是完整的 BEGIN/END 块。"
            }
        }
    }

    private(set) var seed: Data?
    private(set) var publicKeyPEM: String?

    init() {
        if let stored = Keychain.readData(account: Account.privateKey), stored.count == 32 {
            apply(stored)
        }
    }

    var hasKey: Bool { seed != nil }

    // MARK: 操作

    func generate() {
        let key = Curve25519.Signing.PrivateKey()
        store(key.rawRepresentation)
    }

    /// 导入 32 字节裸私钥
    func importSeed(_ data: Data) throws {
        guard data.count == 32 else { throw KeyError.invalidLength }
        _ = try Curve25519.Signing.PrivateKey(rawRepresentation: data)
        store(data)
    }

    /// 导入 openssl 生成的 PKCS#8 PEM 私钥
    func importPEM(_ pem: String) throws {
        let der = try Self.der(fromPEM: pem)
        // PKCS#8 Ed25519 固定 48 字节，种子是最后 32 字节
        guard der.count == 48 else { throw KeyError.invalidPEM }
        try importSeed(Data(der.suffix(32)))
    }

    func clear() {
        seed = nil
        publicKeyPEM = nil
        Keychain.delete(account: Account.privateKey)
    }

    /// 构造和风的 JWT 认证器
    func makeAuth(keyID: String, issuer: String, projectID: String) -> QWeatherJWTAuth? {
        guard let seed else { return nil }
        return QWeatherJWTAuth(keyID: keyID, issuer: issuer, projectID: projectID) { payload in
            let key = try Curve25519.Signing.PrivateKey(rawRepresentation: seed)
            return try key.signature(for: payload)
        }
    }

    // MARK: 内部

    private func store(_ data: Data) {
        Keychain.saveData(data, account: Account.privateKey)
        apply(data)
    }

    private func apply(_ data: Data) {
        seed = data
        publicKeyPEM = Self.publicKeyPEM(from: data)
    }

    /// 32 字节种子 → SPKI 格式的公钥 PEM
    static func publicKeyPEM(from seed: Data) -> String? {
        guard let key = try? Curve25519.Signing.PrivateKey(rawRepresentation: seed) else {
            return nil
        }
        let raw = key.publicKey.rawRepresentation

        // Ed25519 SubjectPublicKeyInfo 的固定前缀
        let prefix: [UInt8] = [
            0x30, 0x2a, 0x30, 0x05, 0x06, 0x03, 0x2b, 0x65, 0x70, 0x03, 0x21, 0x00,
        ]
        var der = Data(prefix)
        der.append(raw)

        return "-----BEGIN PUBLIC KEY-----\n\(der.base64EncodedString())\n-----END PUBLIC KEY-----"
    }

    static func der(fromPEM pem: String) throws -> Data {
        let body = pem
            .components(separatedBy: .newlines)
            .filter { !$0.contains("-----") }
            .joined()
            .replacingOccurrences(of: " ", with: "")

        guard let data = Data(base64Encoded: body) else {
            throw KeyError.invalidPEM
        }
        return data
    }
}
