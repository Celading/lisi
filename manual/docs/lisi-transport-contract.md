# lisi transport 合同说明

`lisi.transport` 是给上层项目消费的稳定 transport 合同层。

它的职责不是替框架实现 HTTP 语义，而是把最容易扩散的 backend 选择、TLS/provider attach 边界与 fallback 留痕先收成可消费的稳定模型。

## 当前公开对象

### `BackendCapabilityRecord`

用于描述某个 backend 候选的能力与边界，当前至少包含：

- `backendId`
- `backendFamily`
- `platformScope`
- `cjScope`
- `supportsTls`
- `supportsX509Verify`
- `supportsStreaming`
- `supportsMultipart`
- `supportsConnectionReuse`
- `experimental`
- `defaultEligible`
- `unsupportedReasons`
- `notes`

### `BackendSelectionRequest`

用于表达上层当前需要的 transport 语义，当前包含：

- `scene`
- `scheme`
- `requiresStreaming`
- `requiresMultipart`
- `requiresX509Verify`
- `preferredBackendHint`
- `allowExperimental`
- `retryAttempt`
- `runtimeHint`

### `BackendSelectionDecision`

用于表达选择结果而不是底层规则细节，当前包含：

- `candidateOrder`
- `selectedBackend`
- `selectedReason`
- `fallbackChain`
- `blockedCandidates`
- `riskLevel`
- `publicPath`
- `observabilityTags`

### `TlsAttachPlan`

用于表达 TLS attach 计划，当前包含：

- `tlsEnabled`
- `providerId`
- `verifyMode`
- `sniHost`
- `x509Profile`
- `handshakeTimeoutMs`
- `canFallback`
- `fallbackReason`

### `FallbackDecisionRecord`

用于表达结构化 fallback 记录，当前包含：

- `fromBackend`
- `toBackend`
- `triggerFamily`
- `triggerPhase`
- `safeToRetry`
- `requestReplayRequired`
- `visibility`
- `finalOutcome`

## 当前内置 backend 语义

`lisi.transport` 当前内置两条最小语义：

- `stdx-default`
  - 当前稳定默认路径
  - `publicPath = stable-default`
- `jinguissl-provider-candidate`
  - 当前 provider-candidate
  - 不是默认 HTTPS listener 路径
  - server attach 边界仍是 `PRECHECK_ONLY`

## 选择规则

- 默认优先回到当前稳定默认路径。
- 只有在 `allowExperimental = true` 且请求语义允许时，实验后端才会进入可选路径。
- 当前 `server` 场景下，`jinguissl-provider-candidate` 会被标成 `SERVER_ATTACH_PRECHECK_ONLY`，不会被当成稳定 listener 路径公开承诺。
- `publicPath` 当前至少会返回：
  - `stable-default`
  - `experimental-only`
  - `unsupported`

## fallback 规则

### 默认建议 fallback 的错误

- `PROVIDER_UNAVAILABLE`
- `CRYPTO_UNAVAILABLE`
- `UNSUPPORTED`

这些错误默认建议回到当前稳定默认路径，并留下结构化 `FallbackDecisionRecord`。

### 可谨慎 retry / fallback 的错误

- `TLS_HANDSHAKE_ERROR`

这类错误会同时表达：

- 是否 `safeToRetry`
- 是否 `requestReplayRequired`

### 不自动降级的错误

- `TLS_VERIFY_ERROR`
- `TLS_PRECHECK_ERROR`
- `BAD_INPUT`
- `COMPLIANCE_REJECTED`

这些错误会被明确标成 `NO_AUTO_FALLBACK`，避免把安全或合规问题静默吞掉。

## 当前边界

- 根包 `lisi` 不重新导出这些类型。
- `lisi.transport` 先以 `client` 侧共享 contract 为主，同时为未来 `server` 复用预留接口位。
- `jinguissl` 当前仍是 provider-candidate，而不是默认 listener 路径。
- 上层项目应消费选择结果、attach 计划与 fallback 记录，而不是自己拼底层 provider 规则。
