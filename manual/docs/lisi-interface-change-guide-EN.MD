# lisi Interface Change Guide

Status: public integration guide  
Audience: service-side callers and framework integrators that consume `lisi`

## Core Change

`lisi` now treats cross-system output as a subpackage responsibility while keeping the root package intentionally small.

- `package lisi` is frozen to 5 root symbols:
  - `ServiceLogger`
  - `NetworkInfo`
  - `getNetworkInfo()`
  - `TlsProfile`
  - `loadTlsServerConfigForHttp2(certPem, keyPem)`
- Richer host, device, disk, and runtime capability lives in subpackages.
- `lisi.net` is the main system-output layer.
- `lisi.runtime` is the generic runtime-governance skeleton.

## Usage Guidance

Use the root package for lightweight compatibility facades:

- compatibility logging
- root-level network status
- TLS readiness precheck returning `TlsProfile`

Use `lisi.net` for structured system-output snapshots:

- `getNetworkInfo()`
- `getHostInfoSnapshot()`
- `getHostInfoSnapshot(preferredPrimaryIp)`
- `getDeviceInfoSnapshot()`
- `getDeviceInfoSnapshot(preferredPrimaryIp)`
- `DefaultDiskProbe`
- `MonitorDiskProbe`
- `DiskUsageSnapshot`

Use `lisi.runtime` when you need generic governance interfaces without pushing business policy into `lisi`:

- `FatalEvent`
- `GuardAction`
- `GuardDecision`
- `RestartPolicy`
- `ServiceGuard`
- `ServiceRuntimeFacade`

## Import Example

```cj
import lisi.ServiceLogger
import lisi.getNetworkInfo
import lisi.loadTlsServerConfigForHttp2
import lisi.net.{DefaultDiskProbe, MonitorDiskProbe, getDeviceInfoSnapshot, getHostInfoSnapshot}
import lisi.runtime.{FatalEvent, GuardDecision, RestartPolicy, ServiceGuard, ServiceRuntimeFacade}
```

Recommended boundaries:

- keep application bootstrap on `package lisi`
- keep richer probing in `package lisi.net`
- do not re-export richer `lisi.net` capability from the root package

## `lisi.net` Contract

### Network

- `getNetworkInfo()` returns a best-effort snapshot with `ips`, `gateway`, and `dns`.
- Empty arrays and `None` are valid outcomes when platform data is missing.

### Host and device data

- `getHostInfoSnapshot()` is the richer v1 host entry point.
- `getHostInfoSnapshot(preferredPrimaryIp)` lets callers override the preferred primary IP.
- `HostInfoSnapshot` currently contains:
  - `hostname`
  - `primaryIp`
  - `ips`
  - `gateway`
  - `dns`
  - `osName`
  - `arch`
  - `timestamp`
- `getDeviceInfoSnapshot()` is the compatibility-view entry point.
- `getDeviceInfoSnapshot(preferredPrimaryIp)` remains available when the caller already knows the primary IP.
- `DeviceInfoSnapshot` currently contains:
  - `hostname`
  - `primaryIp`
  - `ips`
  - `gateway`
  - `dns`
  - `timestamp`

### Disk usage

- `DefaultDiskProbe.snapshot(path)` performs recursive best-effort estimation.
- `MonitorDiskProbe.snapshot(path)` performs entry-limited sampling for faster probing on large directories.
- `DiskUsageSnapshot` includes:
  - `estimated`
  - `sampleLimited`
  - `sampledEntries`

These fields matter because the output is a compatibility estimate rather than kernel-grade storage telemetry.

## `lisi.runtime` Contract

- `FatalEvent` models generic service failure context only.
- `GuardAction` and `GuardDecision` express abstract actions and reasons, not direct restart execution.
- `RestartPolicy` decides on fatal events.
- `ServiceGuard` evaluates fatal events.
- `ServiceRuntimeFacade` builds fatal events and asks a guard for a decision.
- `lisi.runtime` does not ship a strong default restart policy in v1.

## Privacy and Exposure Boundary

- Host, device, and network snapshots may contain operationally sensitive values such as hostname, IPs, gateway, and DNS.
- Callers should define their own redaction and filtering rules before exposing those values to public APIs, logs, or telemetry.
- Empty arrays and `None` are valid outcomes and should be preferred over synthetic identity values.
- `lisi` v1 does not promise stable hardware IDs, serial numbers, MAC-address contracts, or fingerprint-grade device IDs.
- `primaryIp` and related fields are runtime hints, not authentication or licensing identifiers.

## Environment Variable Migration

Preferred names:

- `LISI_DISK_TOTAL_BYTES`
- `LISI_MONITOR_DISK_ENTRY_LIMIT`

Legacy names still accepted:

- `SOONLINK_DISK_TOTAL_BYTES`
- `SOONLINK_MONITOR_DISK_ENTRY_LIMIT`

## Boundary Reminder

- `lisi` owns generic compatibility and system-output capability.
- `lisi.runtime` may own generic governance interfaces, but not business recovery strategy.
- `lisi` should not absorb product-private policy.
- Future capability should prefer subpackages over root-package expansion.
