# lisi

`lisi` is a small Cangjie compatibility layer that sits between service apps/frameworks and `stdx`.
It keeps frequently reused service-side helpers in one place so application code can stay stable across project layouts and platform targets.

## Public Surface

- `package lisi`
  - `ServiceLogger`: lightweight compatibility logger for app-side calls
  - `getNetworkInfo()`: stable network snapshot for service health/status endpoints
  - `loadTlsServerConfigForHttp2()`: compatibility TLS precheck returning a lightweight `TlsProfile`
- `package lisi.logger`
  - structured logger, console handler, memory handler, level model
- `package lisi.net`
  - cross-platform network probing helpers
- `package lisi.net.TlsTool`
  - real `TlsServerConfig` materialization from PEM strings
- `package lisi.term`
  - terminal color/style helpers

## Compatibility Contract

The root package intentionally stays lightweight for app-level compatibility.

- Use `lisi.loadTlsServerConfigForHttp2(certPem, keyPem)` when you only need a build/runtime readiness profile.
- Use `lisi.net.TlsTool.TlsTool.loadTlsServerConfigForHttp2(certPem, keyPem)` when you need an actual `TlsServerConfig` for server bootstrap.

This split keeps older callers stable while still exposing the lower-level TLS helper for frameworks.

## Build

Prerequisites:

- `cjpm` available in `PATH`
- `CANGJIE_STDX_PATH` exported
- Optional for OpenHarmony targets: `DEVECO_CANGJIE_HOME`

Build:

```bash
cjpm build
```

As a dependency in another project:

```toml
[dependencies]
  [dependencies.lisi]
    path = "../lisi"
```

## Layout

```text
lisi/
  cjpm.toml
  README.md
  LICENSE
  src/
    lib.cj
    logger/
    net/
    term/
  _helper/   # local-only archive, ignored by git
```

## Open Source Notes

- The repository root is kept minimal and buildable.
- Local notes, historical snapshots, and editor-specific material live in `_helper/` and are ignored.
- Product-specific experiments were intentionally left out of the public source set.

## License

Apache-2.0.
