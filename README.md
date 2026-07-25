# lisi

`lisi` 是位于服务应用或框架与 `stdx` 之间的一层轻量兼容库。
它把常用的服务侧兼容能力集中在一起，让上层项目在目录结构、平台目标和底层实现变化时仍能保持稳定调用面。

## 公开能力面

- `package lisi`
  - `ServiceLogger`：面向应用调用的轻量兼容日志器
  - `NetworkInfo`：稳定的网络快照模型
  - `getNetworkInfo()`：对 `lisi.net.getNetworkInfo()` 的根级兼容封装
  - `TlsProfile`：轻量 TLS 就绪性描述
  - `loadTlsServerConfigForHttp2()`：返回 `TlsProfile` 的 TLS 预检查入口
- `package lisi.logger`
  - 结构化日志、控制台 handler、内存 handler、日志级别模型
- `package lisi.net`
  - 跨平台网络、主机身份与磁盘探测能力
- `package lisi.net.TlsTool`
  - 从 PEM 字符串生成真实 `TlsServerConfig` 的底层入口
- `package lisi.runtime`
  - 通用服务治理骨架与 fatal-event 模型
- `package lisi.io`
  - provider registry、稳定默认、stream progress、bounded buffering、
    backpressure、lifecycle 与错误映射合同
- `package lisi.transport`
  - backend 选择、TLS attach 计划与 fallback 记录合同
- `package lisi.term`
  - 终端颜色与样式辅助

## 兼容合同

根包刻意保持轻量，只承诺少量稳定入口。

- 根包只公开 `ServiceLogger`、`NetworkInfo`、`getNetworkInfo()`、`TlsProfile`、`loadTlsServerConfigForHttp2()` 这 5 个符号。
- 当你只需要构建期或运行期的 TLS 就绪性描述时，使用 `lisi.loadTlsServerConfigForHttp2(certPem, keyPem)`。
- 当你需要真实 `TlsServerConfig` 参与服务启动时，使用 `lisi.net.TlsTool.TlsTool.loadTlsServerConfigForHttp2(certPem, keyPem)`。

## 根包契约

`package lisi` 是给上层仓颉服务项目使用的稳定兼容 facade。

- 根包要保持小而明确，新的能力不应轻易直接导出到 `src/lib.cj`。
- `README.md`、`src/lib.cj` 与实际源码树必须保持一致后再给上游项目接入。
- 下面这 5 个根符号应视为稳定入口：`ServiceLogger`、`NetworkInfo`、`getNetworkInfo()`、`TlsProfile`、`loadTlsServerConfigForHttp2()`。

### TLS 契约

- `loadTlsServerConfigForHttp2(certPem, keyPem)` 返回的是 `TlsProfile`，不是 `TlsServerConfig`。
- 任一 PEM 为空时，函数会返回 `TlsProfile(enabled: false, ...)`，并跳过底层 TLS 物化。
- 两个 PEM 都非空时，会委托 `lisi.net.TlsTool.TlsTool.loadTlsServerConfigForHttp2(...)` 做兼容预检查。
- 底层 TLS 解析或校验失败会直接向上传递，不会被根包吞掉。
- `TlsProfile.alpn` 当前固定为 `"h2,http/1.1"`，表达的是 HTTP/2 启动意图。
- `TlsProfile.certLength` 与 `TlsProfile.keyLength` 表达的是输入长度，不代表密码学有效性。

### 网络契约

- `getNetworkInfo()` 返回 `ips`、`gateway`、`dns` 三类信息。
- `NetworkInfo.ips` 是 best-effort 结果，可能为空。
- `NetworkInfo.gateway` 是可空值；没有解析到默认网关时保持空。
- `NetworkInfo.dns` 也可能为空。
- 字段顺序应被视为观测结果，而不是严格排序承诺。

### 日志契约

- `ServiceLogger` 是对 `lisi.logger` 的薄封装。
- 根日志器会把 `trace`、`debug`、`info`、`warn`、`error`、`fatal` 映射到 `lisi.logger.Level`。
- 每次调用都通过 `minLevel = Trace` 的控制台 handler 输出，封装本身不做额外等级过滤。
- 这个封装应始终保持最小化，不承载业务恢复策略。

## 子包契约

`lisi.net` 是 `lisi` 承接更丰富跨系统输出能力的主战场，这些能力不应自动提升为根包承诺。

- `getNetworkInfo()` 返回 best-effort 网络快照。
- `getHostInfoSnapshot()` 与 `getHostInfoSnapshot(preferredPrimaryIp)` 返回更丰富的主机快照。
- `getDeviceInfoSnapshot()` 与 `getDeviceInfoSnapshot(preferredPrimaryIp)` 返回兼容视图。
- `DeviceInfoSnapshot` 是兼容视图，`HostInfoSnapshot` 是 v1 主模型。
- 主机、设备、网络快照可能包含 `hostname`、IP、gateway、DNS 等运行态敏感信息。若要暴露到公开 API、日志或遥测，调用方应先做脱敏与过滤。
- `lisi` v1 不承诺稳定硬件 ID、序列号、MAC 地址契约或指纹级设备标识。
- `DefaultDiskProbe` 提供递归式 best-effort 磁盘估算。
- `MonitorDiskProbe` 提供 entry-limited 的快速磁盘采样。
- `DiskUsageSnapshot` 包含 `estimated`、`sampleLimited`、`sampledEntries`，用于表达估算语义。
- `LISI_DISK_TOTAL_BYTES` 与 `LISI_MONITOR_DISK_ENTRY_LIMIT` 是推荐环境变量。
- `SOONLINK_DISK_TOTAL_BYTES` 与 `SOONLINK_MONITOR_DISK_ENTRY_LIMIT` 继续作为兼容读取保留。
- 这些 API 只承载通用能力，不承载产品私有规则。

## Runtime 契约

`lisi.runtime` 是给上层服务使用的轻量治理骨架。

- `FatalEvent` 只表达通用服务故障上下文。
- `GuardAction` 与 `GuardDecision` 只表达抽象动作和原因，不直接控制进程。
- `RestartPolicy`、`ServiceGuard`、`ServiceRuntimeFacade` 构成最小集成面。
- `lisi.runtime` 在 v1 中不提供默认 supervisor、默认重启流程或业务恢复策略。

## Transport 契约

`lisi.transport` 用来承接 `backend selection`、`TLS/provider attach` 与 `fallback` 规则，不把这类复杂度抬进根包。

- `BackendCapabilityRecord` 描述 backend 的能力、实验性与默认资格。
- `BackendSelectionRequest` 表达场景、TLS/X509 要求、streaming/multipart 要求以及实验能力开关。
- `BackendSelectionDecision` 返回候选顺序、最终选中结果、blocked candidates、fallback chain 与 observability tags。
- `TlsAttachPlan` 表达 TLS 是否启用、providerId、verifyMode、x509Profile、handshake timeout 以及是否允许 fallback。
- `FallbackDecisionRecord` 表达从哪个 backend 回退、触发原因、是否允许 retry、是否需要 request replay 以及最终结果。
- 当前内置合同会把 `jinguissl` 表达为 `provider-candidate`，并明确 `server attach` 边界仍是 `PRECHECK_ONLY`。
- `PROVIDER_UNAVAILABLE`、`CRYPTO_UNAVAILABLE`、`UNSUPPORTED` 默认建议回到当前稳定默认路径。
- `TLS_VERIFY_ERROR`、`TLS_PRECHECK_ERROR`、`BAD_INPUT`、`COMPLIANCE_REJECTED` 不会被自动静默降级。

## IO Provider 契约

`lisi.io` 是独立于 HTTP 语义和具体系统 API 的 IO provider 合同层。

- contract version 为 `1`；
- `std-fs-blocking` 是唯一稳定默认 provider；
- `native-platform-experimental` 必须显式 opt-in，并始终返回
  `EXPERIMENTAL_NOT_PRODUCTION_VERIFIED`；
- `IoReadResult` / `IoWriteResult` 区分 partial progress、`NO_PROGRESS` 与
  `EOF`，零字节不能静默冒充成功；
- `IoBufferPolicy` 固定 max/high/low 水位与 producer pause/resume 语义；
- cancellation 优先于 timeout，backend 错误会映射为稳定的
  `IoFailureKind`；
- `IoCloseGuard` 让首次 close 与 double-close 可观察且幂等；
- provider 未声明的操作必须返回 `UNSUPPORTED_OPERATION`，不能隐式降级。

该合同只冻结 provider 与 stream 语义，不表示 native backend 已实现、
已验证或可替换稳定默认路径。

## 后续边界

- `lisi` 后续可以继续通过子包扩展通用 runtime 或系统输出能力，但不应膨胀根包。
- `lisi` 不应吸收产品私有的重启规则、解码策略或服务内部 fatal 处理。

## 构建

前提：

- `PATH` 中可用 `cjpm`
- 已导出 `CANGJIE_STDX_PATH`
- 若涉及 OpenHarmony 目标，可选配置 `DEVECO_CANGJIE_HOME`

构建命令：

```bash
cjpm build
```

作为其他项目依赖：

```toml
[dependencies]
  [dependencies.lisi]
    path = "../lisi"
```

## 文档

- 中文主文档：`README.md`
- 英文说明：`README-EN.MD`
- 公开文档入口：`manual/docs/README.md`
- transport 合同说明：`manual/docs/lisi-transport-contract.md`
- IO provider 合同说明：`manual/docs/lisi-io-provider-contract.md`

## 目录

```text
lisi/
  cjpm.toml
  README.md
  README-EN.MD
  LICENSE
  manual/
    docs/
      README.md
      README-EN.MD
      lisi-interface-change-guide.md
      lisi-interface-change-guide-EN.MD
      lisi-transport-contract.md
      lisi-transport-contract-EN.MD
      lisi-runtime-example.md
      lisi-runtime-example-EN.MD
  src/
    lib.cj
    logger/
    net/
    runtime/
    io/
    transport/
    term/
```

## 开源说明

- 仓库根保持最小且可构建。
- 公开文档统一收敛到 `manual/docs/`。
- 系统输出 API 返回的是 best-effort 运行态信息，调用方应自行决定对外暴露时的脱敏策略。
- 产品私有实验内容不应进入公开源码主线。

## License

Apache-2.0.
