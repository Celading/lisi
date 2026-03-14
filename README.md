# CangjieApi2

仓颉 API 扩展库：封装服务端常用能力，屏蔽 stdx 接口差异与版本变动，便于业务项目（如 [Ignite](https://github.com/...)）统一依赖。

## 功能

- **TLS 服务端配置**：从 PEM 字符串加载证书与私钥，得到可用于 HTTP/2 + HTTP/1.1 的 `TlsServerConfig`，内部使用 stdx 推荐的 `X509Certificate.decodeFromPem`、`GeneralPrivateKey.decodeFromPem`，避免业务层直接依赖 `stdx.crypto.x509` / `stdx.crypto.keys` 的具体类型。

## 依赖

- 仓颉编译器 `cjc` 1.0.0+
- 仓颉标准扩展库 `stdx`（通过 `CANGJIE_STDX_PATH` 指定路径）

## 使用

```cangjie
import stdx.net.tls.TlsServerConfig   // 仅用于类型，不直接使用 x509/keys
import lisi

let certPem = "-----BEGIN CERTIFICATE-----\n..."
let keyPem  = "-----BEGIN PRIVATE KEY-----\n..."

let tlsConfig = lisi.loadTlsServerConfigForHttp2(certPem, keyPem)
// 用于 stdx ServerBuilder：builder.tlsConfig(tlsConfig)
```

## 作为依赖

在业务项目 `cjpm.toml` 中：

```toml
[dependencies]
  [dependencies.lisi]
    path = "../CangjieApi2"
```

并保留对 stdx 的 `bin-dependencies`（因 `TlsServerConfig` 等类型来自 stdx）。

## 项目结构

```
CangjieApi2/
├── cjpm.toml
├── README.md
└── src/
    └── tls.cj    # TLS 服务端配置加载
```

## 许可证

与上游 Ignite 一致（如 Apache-2.0）。
