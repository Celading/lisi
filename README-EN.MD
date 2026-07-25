# lisi

`lisi` is a small Cangjie compatibility layer that sits between service apps/frameworks and `stdx`.
It keeps frequently reused service-side helpers in one place so application code can stay stable across project layouts and platform targets.

## Public Surface

- `package lisi`
  - `ServiceLogger`: lightweight compatibility logger for app-side calls
  - `NetworkInfo`: stable network snapshot model for service health/status endpoints
  - `getNetworkInfo()`: root-level compatibility wrapper over `lisi.net.getNetworkInfo()`
  - `TlsProfile`: lightweight TLS readiness profile
  - `loadTlsServerConfigForHttp2()`: compatibility TLS precheck returning `TlsProfile`
- `package lisi.logger`
  - structured logger, console handler, memory handler, level model
- `package lisi.net`
  - cross-platform network, host identity, and disk probe helpers
- `package lisi.net.TlsTool`
  - real `TlsServerConfig` materialization from PEM strings
- `package lisi.runtime`
  - generic service runtime guard skeletons and fatal-event models
- `package lisi.io`
  - provider registry, stable default, stream progress, bounded buffering,
    backpressure, lifecycle, and error-mapping contracts
- `package lisi.transport`
  - backend-selection, TLS-attach, and fallback contract models
- `package lisi.term`
  - terminal color/style helpers

## Compatibility Contract

The root package intentionally stays lightweight for app-level compatibility.

- The root package only exposes `ServiceLogger`, `NetworkInfo`, `getNetworkInfo()`, `TlsProfile`, and `loadTlsServerConfigForHttp2()`.
- Use `lisi.loadTlsServerConfigForHttp2(certPem, keyPem)` when you only need a build/runtime readiness profile.
- Use `lisi.net.TlsTool.TlsTool.loadTlsServerConfigForHttp2(certPem, keyPem)` when you need an actual `TlsServerConfig` for server bootstrap.

## IO Provider Contract

`lisi.io` keeps provider and stream behavior independent from HTTP semantics
and concrete platform APIs.

- contract version is `1`;
- `std-fs-blocking` is the only stable default provider;
- `native-platform-experimental` requires explicit opt-in and remains
  `EXPERIMENTAL_NOT_PRODUCTION_VERIFIED`;
- read/write results distinguish partial progress, `NO_PROGRESS`, and `EOF`;
- buffer max/high/low watermarks define producer pause/resume behavior;
- cancellation precedes timeout and backend failures map to stable kinds;
- close ownership is explicit and double-close is observable and idempotent;
- undeclared operations return `UNSUPPORTED_OPERATION`.

This freezes a contract only. It does not claim that a native backend is
implemented, verified, or eligible to replace the stable default.

## Build

Prerequisites:

- `cjpm` available in `PATH`
- `CANGJIE_STDX_PATH` exported
- Optional for OpenHarmony targets: `DEVECO_CANGJIE_HOME`

Build:

```bash
cjpm build
```

## Documentation

- Chinese primary documentation: [README.md](README.md)
- Public docs entry: [manual/docs/README.md](manual/docs/README.md)
- Transport contract doc: [manual/docs/lisi-transport-contract.md](manual/docs/lisi-transport-contract.md)
- IO provider contract doc: [manual/docs/lisi-io-provider-contract-EN.MD](manual/docs/lisi-io-provider-contract-EN.MD)

## License

Apache-2.0.
