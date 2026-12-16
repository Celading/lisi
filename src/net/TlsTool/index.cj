package lisi.net.TlsTool

import stdx.crypto.common.{Pem, PemEntry, DerBlob, PrivateKey}
import stdx.net.tls.TlsServerConfig
import stdx.crypto.x509.X509Certificate

public class TlsTool{
    /// 从 PEM 字符串加载 TLS 服务端配置，并启用 HTTP/2 + HTTP/1.1 ALPN。
    /// 证书链使用 stdx 官方推荐 API（X509Certificate.decodeFromPem）。
    /// 私钥不使用 GeneralPrivateKey.decodeFromPem：stdx 1.2.0.1 上它会走到
    /// GeneralPrivateKey.describe 并触发 SIGABRT（stdx/crypto/keys/keys.cj:240）。
    /// 这里用 RawPemPrivateKey 包裹原始 DER，跳过 describe / 具体算法类型解析。
    ///
    /// - certPem: 证书 PEM 内容（可含多张证书，decodeFromPem 返回 Array）
    /// - keyPem: 私钥 PEM 内容
    /// - 返回: 已设置 supportedAlpnProtocols = ["h2", "http/1.1"] 的 TlsServerConfig，可直接用于 ServerBuilder.tlsConfig(...)
    public static func loadTlsServerConfigForHttp2(certPem: String, keyPem: String): TlsServerConfig {
        let certChain = X509Certificate.decodeFromPem(certPem)
        let certKey = decodePrivateKeyWithoutDescribeOrThrow(keyPem)
        var tlsConfig = TlsServerConfig(certChain, certKey)
        tlsConfig.supportedAlpnProtocols = ["h2", "http/1.1"]
        tlsConfig
    }
}

class RawPemPrivateKey <: PrivateKey {
    private let pemLabel: String
    private let derBody: DerBlob

    init(pemLabel: String, derBody: DerBlob) {
        this.pemLabel = pemLabel
        this.derBody = derBody
    }

    public func encodeToDer(): DerBlob {
        derBody
    }

    public func encodeToDer(password!: ?String): DerBlob {
        if (password.isSome()) {
            throw Exception("raw PEM private-key wrapper does not support encrypted re-encode")
        }
        derBody
    }

    public func encodeToPem(): PemEntry {
        PemEntry(pemLabel, derBody)
    }

    public func encodeToPem(password!: ?String): PemEntry {
        if (password.isSome()) {
            throw Exception("raw PEM private-key wrapper does not support encrypted re-encode")
        }
        encodeToPem()
    }

    public override func toString(): String {
        "RawPemPrivateKey(${pemLabel}, ${derBody.size} bytes)"
    }

    public static func decodeDer(encoded: DerBlob): PrivateKey {
        let _ = encoded
        throw Exception("RawPemPrivateKey.decodeDer is unsupported")
    }

    public static func decodeDer(encoded: DerBlob, password!: ?String): PrivateKey {
        let _ = encoded
        let _ = password
        throw Exception("RawPemPrivateKey.decodeDer with encrypted input is unsupported")
    }

    public static func decodeFromPem(text: String): PrivateKey {
        let _ = text
        throw Exception("RawPemPrivateKey.decodeFromPem is unsupported")
    }

    public static func decodeFromPem(text: String, password!: ?String): PrivateKey {
        let _ = text
        let _ = password
        throw Exception("RawPemPrivateKey.decodeFromPem with encrypted input is unsupported")
    }
}

func decodePrivateKeyWithoutDescribeOrThrow(keyPem: String): PrivateKey {
    var sawPrivateKeyEntry = false

    for (entry in Pem.decode(keyPem)) {
        if (entry.body.isNone()) {
            continue
        }
        let body = entry.body.getOrThrow()
        if (supportsRawPemPrivateKeyLabel(entry.label)) {
            sawPrivateKeyEntry = true
            return RawPemPrivateKey(entry.label, body)
        }
        if (entry.label == PemEntry.LABEL_ENCRYPTED_PRIVATE_KEY) {
            throw Exception("raw PEM private-key wrapper does not support encrypted PEM without password input")
        }
    }

    if (!sawPrivateKeyEntry) {
        throw Exception("No supported private key entry found in PEM.")
    }

    throw Exception("raw PEM private-key wrapper could not find a supported unencrypted key entry")
}

func supportsRawPemPrivateKeyLabel(label: String): Bool {
    label == PemEntry.LABEL_RSA_PRIVATE_KEY ||
    label == PemEntry.LABEL_EC_PRIVATE_KEY ||
    label == PemEntry.LABEL_SM2_PRIVATE_KEY ||
    label == PemEntry.LABEL_PRIVATE_KEY
}
