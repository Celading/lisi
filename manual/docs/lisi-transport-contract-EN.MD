# lisi Transport Contract

`lisi.transport` is the stable transport-contract layer consumed by upper-level projects.

Its job is not to implement HTTP semantics for frameworks. Its job is to keep backend selection, TLS/provider attach boundaries, and fallback records in a stable and reusable shape.

## Public Models

### `BackendCapabilityRecord`

Describes a backend candidate and currently includes:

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

Describes the caller's transport needs and currently includes:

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

Returns a structured decision instead of raw backend rules and currently includes:

- `candidateOrder`
- `selectedBackend`
- `selectedReason`
- `fallbackChain`
- `blockedCandidates`
- `riskLevel`
- `publicPath`
- `observabilityTags`

### `TlsAttachPlan`

Describes the TLS attach plan and currently includes:

- `tlsEnabled`
- `providerId`
- `verifyMode`
- `sniHost`
- `x509Profile`
- `handshakeTimeoutMs`
- `canFallback`
- `fallbackReason`

### `FallbackDecisionRecord`

Provides a structured fallback record and currently includes:

- `fromBackend`
- `toBackend`
- `triggerFamily`
- `triggerPhase`
- `safeToRetry`
- `requestReplayRequired`
- `visibility`
- `finalOutcome`

## Built-In Backend Semantics

`lisi.transport` currently ships two minimal built-in paths:

- `stdx-default`
  - current stable default path
  - `publicPath = stable-default`
- `jinguissl-provider-candidate`
  - current provider candidate
  - not the default HTTPS listener path
  - server attach boundary remains `PRECHECK_ONLY`

## Selection Rules

- The default behavior prefers the current stable default path.
- Experimental candidates only participate when `allowExperimental = true` and the request shape allows them.
- In the current `server` scene, `jinguissl-provider-candidate` is blocked as `SERVER_ATTACH_PRECHECK_ONLY` and is not presented as a stable listener commitment.
- `publicPath` currently returns:
  - `stable-default`
  - `experimental-only`
  - `unsupported`

## Fallback Rules

### Errors that recommend fallback by default

- `PROVIDER_UNAVAILABLE`
- `CRYPTO_UNAVAILABLE`
- `UNSUPPORTED`

These cases recommend returning to the current stable default path and produce a structured `FallbackDecisionRecord`.

### Errors that may allow careful retry or fallback

- `TLS_HANDSHAKE_ERROR`

These cases explicitly report:

- whether the request is `safeToRetry`
- whether `requestReplayRequired` is true

### Errors that do not auto-downgrade

- `TLS_VERIFY_ERROR`
- `TLS_PRECHECK_ERROR`
- `BAD_INPUT`
- `COMPLIANCE_REJECTED`

These cases are marked as `NO_AUTO_FALLBACK` so security and compliance failures are not silently downgraded.

## Current Boundary

- The root package `lisi` does not re-export these models.
- `lisi.transport` currently focuses on a shared `client`-side contract while reserving room for future `server` reuse.
- `jinguissl` remains a provider candidate rather than a default listener path.
- Upper layers should consume decision results, attach plans, and fallback records instead of rebuilding provider rules themselves.
