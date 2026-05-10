# lisi 接口变动说明

状态：公开集成文档  
面向：使用 `lisi` 的服务端项目与框架集成方

## 这次变动的核心

`lisi` 现在把“跨系统输出能力”正式收敛到子包，同时继续保持根包极小。

- `package lisi` 冻结为 5 个根符号：
  - `ServiceLogger`
  - `NetworkInfo`
  - `getNetworkInfo()`
  - `TlsProfile`
  - `loadTlsServerConfigForHttp2(certPem, keyPem)`
- 更丰富的主机、设备、磁盘与运行时能力放在子包中。
- `lisi.net` 承接更强的系统输出能力。
- `lisi.runtime` 承接通用治理骨架接口。
- `lisi.transport` 承接 backend 选择、TLS attach 计划与 fallback 合同。

## 调用建议

只需要轻量兼容 facade 时，使用根包：

- 应用或服务兼容日志
- 根级网络状态获取
- 返回 `TlsProfile` 的 TLS 就绪性预检查

需要结构化系统输出时，使用 `lisi.net`：

- `getNetworkInfo()`
- `getHostInfoSnapshot()`
- `getHostInfoSnapshot(preferredPrimaryIp)`
- `getDeviceInfoSnapshot()`
- `getDeviceInfoSnapshot(preferredPrimaryIp)`
- `DefaultDiskProbe`
- `MonitorDiskProbe`
- `DiskUsageSnapshot`

需要通用治理接口但不希望把业务策略塞进 `lisi` 时，使用 `lisi.runtime`：

- `FatalEvent`
- `GuardAction`
- `GuardDecision`
- `RestartPolicy`
- `ServiceGuard`
- `ServiceRuntimeFacade`

需要稳定的 transport/backend 选择合同而不想直接理解 provider 细节时，使用 `lisi.transport`：

- `BackendCapabilityRecord`
- `BackendSelectionRequest`
- `BackendSelectionDecision`
- `TlsAttachPlan`
- `FallbackDecisionRecord`

## 导入示例

```cj
import lisi.ServiceLogger
import lisi.getNetworkInfo
import lisi.loadTlsServerConfigForHttp2
import lisi.net.{DefaultDiskProbe, MonitorDiskProbe, getDeviceInfoSnapshot, getHostInfoSnapshot}
import lisi.runtime.{FatalEvent, GuardDecision, RestartPolicy, ServiceGuard, ServiceRuntimeFacade}
import lisi.transport.{BackendSelectionDecision, BackendSelectionRequest, FallbackDecisionRecord, TlsAttachPlan}
```

推荐边界：

- 应用启动与稳定兼容入口继续放在 `package lisi`
- 更丰富的系统探测能力放在 `package lisi.net`
- transport/backend 选择与 fallback 合同放在 `package lisi.transport`
- 不要要求根包重新导出 `lisi.net` 的 richer 能力

## `lisi.net` 契约

### 网络

- `getNetworkInfo()` 返回包含 `ips`、`gateway`、`dns` 的 best-effort 快照。
- 平台数据缺失时，应接受空数组或 `None`，而不是把它当成硬失败。

### 主机与设备信息

- `getHostInfoSnapshot()` 是 v1 主模型入口。
- `getHostInfoSnapshot(preferredPrimaryIp)` 允许调用方显式指定首选主 IP。
- `HostInfoSnapshot` 当前包含：
  - `hostname`
  - `primaryIp`
  - `ips`
  - `gateway`
  - `dns`
  - `osName`
  - `arch`
  - `timestamp`
- `getDeviceInfoSnapshot()` 是兼容视图入口。
- `getDeviceInfoSnapshot(preferredPrimaryIp)` 保留给已经知道主 IP 的调用方。
- `DeviceInfoSnapshot` 当前包含：
  - `hostname`
  - `primaryIp`
  - `ips`
  - `gateway`
  - `dns`
  - `timestamp`

### 磁盘使用量

- `DefaultDiskProbe.snapshot(path)` 做递归式 best-effort 估算。
- `MonitorDiskProbe.snapshot(path)` 做 entry-limited 采样，适合大目录快速探测。
- `DiskUsageSnapshot` 会带出：
  - `estimated`
  - `sampleLimited`
  - `sampledEntries`

这些字段很重要，因为这里表达的是兼容层估算结果，不是内核级精确磁盘遥测。

## `lisi.runtime` 契约

- `FatalEvent` 只表达通用服务故障上下文，不承接业务私有字段。
- `GuardAction` 与 `GuardDecision` 只表达抽象动作与原因，不直接执行重启。
- `RestartPolicy` 负责对 fatal event 做决策。
- `ServiceGuard` 负责评估 fatal event。
- `ServiceRuntimeFacade` 负责构建 fatal event 并向 guard 请求决策。
- `lisi.runtime` 在 v1 中不提供强默认重启策略。

## `lisi.transport` 契约

- `BackendCapabilityRecord` 描述 backend 的能力、实验性与默认资格。
- `BackendSelectionRequest` 描述调用场景、TLS/X509 要求、streaming/multipart 要求与实验后端开关。
- `BackendSelectionDecision` 返回候选顺序、选中 backend、blocked candidates、fallback chain、riskLevel 与 observability tags。
- `TlsAttachPlan` 表达 TLS/provider attach 计划。
- `FallbackDecisionRecord` 表达结构化 fallback 结果，而不是只打一行日志。
- 当前内置合同把 `jinguissl` 表达为 `provider-candidate`，并明确 `server attach` 边界仍是 `PRECHECK_ONLY`。
- `PROVIDER_UNAVAILABLE`、`CRYPTO_UNAVAILABLE`、`UNSUPPORTED` 默认建议回到稳定默认路径。
- `TLS_VERIFY_ERROR`、`TLS_PRECHECK_ERROR`、`BAD_INPUT`、`COMPLIANCE_REJECTED` 不自动降级。

## 隐私与暴露边界

- 主机、设备、网络快照可能包含 `hostname`、IP、gateway、DNS 等运行态敏感信息。
- 调用方在把这些值输出到公开 API、日志或遥测之前，应自行决定脱敏与过滤策略。
- 空数组与 `None` 是合法结果，优先接受空值，不要伪造稳定身份标识。
- `lisi` v1 不承诺稳定硬件 ID、序列号、MAC 地址契约或指纹级设备 ID。
- `primaryIp` 一类字段只用于运行态观察，不应用作认证、授权或许可标识。

## 环境变量迁移

推荐名称：

- `LISI_DISK_TOTAL_BYTES`
- `LISI_MONITOR_DISK_ENTRY_LIMIT`

兼容读取的历史名称：

- `SOONLINK_DISK_TOTAL_BYTES`
- `SOONLINK_MONITOR_DISK_ENTRY_LIMIT`

建议：

- 新项目统一使用 `LISI_*`
- 旧项目可以暂时保留 `SOONLINK_*`
- 不要继续往 `lisi` 里引入新的产品私有环境变量前缀

## 边界提醒

- `lisi` 负责通用兼容与系统输出能力。
- `lisi.runtime` 可以承接通用治理接口，但不承接业务恢复策略。
- `lisi` 不负责产品私有的播放器、业务状态机或服务治理规则。
- 未来若新增能力，优先先放子包，而不是扩根包。
