# lisi IO Provider Contract

`lisi.io` v1 freezes provider selection, stream progress, bounded buffering,
backpressure, lifecycle, and error-mapping semantics. It does not implement
HTTP and does not claim that any native backend is production-ready.

## Provider Registry

The built-in registry contains two declarations:

- `std-fs-blocking`
  - the only stable default;
  - aliases: `std-fs`, `blocking`, and `default`;
  - declares `READ / WRITE / FLUSH / CLOSE`;
  - default buffer limit: `64 KiB`.
- `native-platform-experimental`
  - aliases: `native` and `platform-native`;
  - requires `allowExperimental = true`;
  - remains `EXPERIMENTAL_NOT_PRODUCTION_VERIFIED` even when explicitly selected;
  - a real platform implementation and production promotion are outside v1.

Provider ids and aliases must be unique. Exactly one stable default must exist,
and it must be the stable `std-fs-blocking` provider with a positive buffer
limit.

## Selection Policy

`IoPolicy` carries a preferred provider, experimental opt-in, required
operations, and a caller buffer ceiling. `maxBufferedBytes = 0` uses the
provider default; negative values are rejected as an invalid policy. Selection
order is preferred provider, stable default, then remaining candidates.
Unavailable, disabled experimental, or capability-incomplete candidates are
retained in `blockedCandidates`.

An experimental selection always carries the stable default in its fallback
chain and never becomes a production-verification claim.

## Stream Progress

- `Progress` carries a positive byte count within the requested range;
- `NoProgress` carries zero bytes and is governed by a bounded retry budget;
- read `Eof` is a separate zero-byte turn after any final progress;
- write never reports `Eof`;
- zero bytes never silently mean successful progress.

`IoNoProgressGuard` returns `NO_PROGRESS_LIMIT_EXCEEDED` after the configured
budget and resets after progress or EOF.

## Buffering And Backpressure

`IoBufferPolicy` defines max, high, and low watermarks. Producers pause at the
high watermark and resume only at or below the low watermark. Reaching max is
`SATURATED`; exceeding max returns `BUFFER_LIMIT_EXCEEDED`.

## Cancellation, Timeout, And Errors

- cancellation wins when cancellation and timeout are both visible;
- timeout remains typed and does not imply automatic retry;
- closed, unsupported, and unknown backend failures remain distinct;
- unsupported flush must be reported instead of being treated as success.

## Lifecycle

`IoCloseSemantics` distinguishes caller-owned and adapter-owned idempotent
lifecycles. The first `IoCloseGuard.close()` returns `CLOSED_NOW`; later calls
return `ALREADY_CLOSED`. Shared-reference lifecycle is not promised by v1 and
requires real reference-count behavior before entering the contract.

## Current Non-Claims

- no native provider runtime;
- no zero-copy or performance claim;
- no default flip;
- no proof that any consumer uses a real source/sink yet;
- real transport acceptance requires separate consumer adaptation and behavior tests.
