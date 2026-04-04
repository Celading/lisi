package lisi.net

import std.convert.*
import std.env.getVariable
import std.fs.{Directory, FileInfo}
import std.process.executeWithOutput
import std.regex.Regex
import std.time.DateTime

/// Best-effort disk usage snapshot for a path.
/// The values are compatibility-oriented estimates rather than kernel-level filesystem totals.
public class DiskUsageSnapshot {
    public var totalBytes: Int64 = 0
    public var usedBytes: Int64 = 0
    public var freeBytes: Int64 = 0
    public var mountPoint: String = "/"
    public var timestamp: Int64 = 0
    public var estimated: Bool = true
    public var sampleLimited: Bool = false
    public var sampledEntries: Int64 = 0

    public init() {}
}

/// Recursive best-effort disk probe.
public class DefaultDiskProbe {
    let defaultTotalBytes: Int64

    public init() {
        this.defaultTotalBytes = readConfiguredInt(
            "LISI_DISK_TOTAL_BYTES",
            "SOONLINK_DISK_TOTAL_BYTES",
            100 * 1024 * 1024 * 1024
        )
    }

    public init(defaultTotalBytes: Int64) {
        this.defaultTotalBytes = defaultTotalBytes
    }

    public func snapshot(path: String): DiskUsageSnapshot {
        let snap = DiskUsageSnapshot()
        let mount = if (path.size > 0) { path } else { "/" }
        let used = dirSizeBestEffort(mount)
        let total = if (defaultTotalBytes > used) { defaultTotalBytes } else { used + 1 }

        snap.totalBytes = total
        snap.usedBytes = used
        snap.freeBytes = if (total > used) { total - used } else { 0 }
        snap.mountPoint = mount
        snap.timestamp = nowTimestamp()
        snap.estimated = true
        snap.sampleLimited = false
        snap.sampledEntries = 0
        snap
    }
}

/// Entry-limited best-effort disk probe for faster sampling on large directories.
public class MonitorDiskProbe {
    let defaultTotalBytes: Int64
    let entryLimit: Int64

    public init() {
        this.defaultTotalBytes = readConfiguredInt(
            "LISI_DISK_TOTAL_BYTES",
            "SOONLINK_DISK_TOTAL_BYTES",
            100 * 1024 * 1024 * 1024
        )
        this.entryLimit = readConfiguredInt(
            "LISI_MONITOR_DISK_ENTRY_LIMIT",
            "SOONLINK_MONITOR_DISK_ENTRY_LIMIT",
            256
        )
    }

    public init(defaultTotalBytes: Int64, entryLimit: Int64) {
        this.defaultTotalBytes = defaultTotalBytes
        this.entryLimit = if (entryLimit > 0) { entryLimit } else { 256 }
    }

    public func snapshot(path: String): DiskUsageSnapshot {
        let snap = DiskUsageSnapshot()
        let mount = if (path.size > 0) { path } else { "/" }
        let estimate = estimatePathUsage(mount, entryLimit)
        let used = estimate.usedBytes
        let total = if (defaultTotalBytes > used) { defaultTotalBytes } else { used + 1 }

        snap.totalBytes = total
        snap.usedBytes = used
        snap.freeBytes = if (total > used) { total - used } else { 0 }
        snap.mountPoint = mount
        snap.timestamp = nowTimestamp()
        snap.estimated = true
        snap.sampleLimited = estimate.sampleLimited
        snap.sampledEntries = estimate.sampledEntries
        snap
    }
}

/// Richer host/runtime snapshot that can evolve without changing the root package contract.
public struct HostInfoSnapshot {
    public let hostname: String
    public let primaryIp: String
    public let ips: Array<String>
    public let gateway: ?String
    public let dns: Array<String>
    public let osName: String
    public let arch: String
    public let timestamp: Int64

    public init(
        hostname: String,
        primaryIp: String,
        ips: Array<String>,
        gateway: ?String,
        dns: Array<String>,
        osName: String,
        arch: String,
        timestamp: Int64
    ) {
        this.hostname = hostname
        this.primaryIp = primaryIp
        this.ips = ips
        this.gateway = gateway
        this.dns = dns
        this.osName = osName
        this.arch = arch
        this.timestamp = timestamp
    }
}

/// Compatibility view preserved for callers that only depend on the legacy shape.
public struct DeviceInfoSnapshot {
    public let hostname: String
    public let primaryIp: String
    public let ips: Array<String>
    public let gateway: ?String
    public let dns: Array<String>
    public let timestamp: Int64

    public init(
        hostname: String,
        primaryIp: String,
        ips: Array<String>,
        gateway: ?String,
        dns: Array<String>,
        timestamp: Int64
    ) {
        this.hostname = hostname
        this.primaryIp = primaryIp
        this.ips = ips
        this.gateway = gateway
        this.dns = dns
        this.timestamp = timestamp
    }
}

public func getHostInfoSnapshot(): HostInfoSnapshot {
    getHostInfoSnapshot("")
}

public func getHostInfoSnapshot(preferredPrimaryIp: String): HostInfoSnapshot {
    let network = getNetworkInfo()
    makeHostInfoSnapshot(
        readHostname(),
        network,
        preferredPrimaryIp,
        currentOsName(),
        readArchitecture(),
        nowTimestamp()
    )
}

public func getDeviceInfoSnapshot(): DeviceInfoSnapshot {
    deviceInfoFromHostInfo(getHostInfoSnapshot())
}

public func getDeviceInfoSnapshot(preferredPrimaryIp: String): DeviceInfoSnapshot {
    deviceInfoFromHostInfo(getHostInfoSnapshot(preferredPrimaryIp))
}

class PathUsageEstimate {
    let usedBytes: Int64
    let sampledEntries: Int64
    let sampleLimited: Bool

    init(usedBytes: Int64, sampledEntries: Int64, sampleLimited: Bool) {
        this.usedBytes = usedBytes
        this.sampledEntries = sampledEntries
        this.sampleLimited = sampleLimited
    }
}

func dirSizeBestEffort(path: String): Int64 {
    try {
        let info = FileInfo(path)
        if (!info.isDirectory()) {
            return info.size
        }
    } catch (_: Exception) {
        return 0
    }

    var total: Int64 = 0
    try {
        let entries = Directory.readFrom(path)
        for (entry in entries) {
            let entryPath = entry.path.toString()
            if (entry.isDirectory()) {
                total += dirSizeBestEffort(entryPath)
            } else {
                total += entry.size
            }
        }
    } catch (_: Exception) {
        return total
    }
    total
}

func estimatePathUsage(path: String, entryLimit: Int64): PathUsageEstimate {
    try {
        let info = FileInfo(path)
        if (!info.isDirectory()) {
            return PathUsageEstimate(info.size, 1, false)
        }
    } catch (_: Exception) {
        return PathUsageEstimate(0, 0, false)
    }

    var total: Int64 = 0
    var seen: Int64 = 0
    var sampleLimited = false
    try {
        let entries = Directory.readFrom(path)
        for (entry in entries) {
            if (seen >= entryLimit) {
                sampleLimited = true
                break
            }
            if (!entry.isDirectory()) {
                total += entry.size
            }
            seen += 1
        }
    } catch (_: Exception) {
        return PathUsageEstimate(total, seen, sampleLimited)
    }
    PathUsageEstimate(total, seen, sampleLimited)
}

func makeHostInfoSnapshot(
    hostname: String,
    network: NetworkInfo,
    preferredPrimaryIp: String,
    osName: String,
    arch: String,
    timestamp: Int64
): HostInfoSnapshot {
    HostInfoSnapshot(
        hostname,
        resolvePrimaryIp(preferredPrimaryIp, network.ips),
        network.ips,
        network.gateway,
        network.dns,
        osName,
        arch,
        timestamp
    )
}

func deviceInfoFromHostInfo(host: HostInfoSnapshot): DeviceInfoSnapshot {
    DeviceInfoSnapshot(
        host.hostname,
        host.primaryIp,
        host.ips,
        host.gateway,
        host.dns,
        host.timestamp
    )
}

func resolvePrimaryIp(preferredPrimaryIp: String, ips: Array<String>): String {
    if (preferredPrimaryIp.size > 0) {
        return preferredPrimaryIp
    }
    if (ips.size > 0) {
        return ips[0]
    }
    ""
}

func readConfiguredInt(primaryKey: String, legacyKey: String, fallback: Int64): Int64 {
    if (let Some(value) <- readEnvInt(primaryKey)) {
        return value
    }
    if (let Some(value) <- readEnvInt(legacyKey)) {
        return value
    }
    fallback
}

func readEnvInt(key: String): ?Int64 {
    if (let Some(raw) <- getVariable(key)) {
        if (raw.size > 0) {
            try {
                return Some(Int64.parse(raw))
            } catch (_: Exception) {
                return None
            }
        }
    }
    None
}

func readHostname(): String {
    let fromEnv =
        getVariable("HOSTNAME") ??
        getVariable("COMPUTERNAME") ??
        getVariable("HOST") ??
        ""
    if (fromEnv.size > 0) {
        return fromEnv
    }

    let fromCommand = readHostnameFromCommand()
    if (fromCommand.size > 0) {
        return fromCommand
    }
    "localhost"
}

@When[os == "Windows"]
func currentOsName(): String {
    "Windows"
}

@When[os == "Linux"]
func currentOsName(): String {
    "Linux"
}

@When[os == "macOS"]
func currentOsName(): String {
    "macOS"
}

@When[os == "Windows"]
func readHostnameFromCommand(): String {
    let (code, stdout, _) = executeWithOutput("cmd", ["/C", "hostname"])
    if (code == 0) {
        return firstToken(String.fromUtf8(stdout))
    }
    ""
}

@When[os == "Linux"]
func readHostnameFromCommand(): String {
    let (code, stdout, _) = executeWithOutput("hostname", [])
    if (code == 0) {
        return firstToken(String.fromUtf8(stdout))
    }
    ""
}

@When[os == "macOS"]
func readHostnameFromCommand(): String {
    let (code, stdout, _) = executeWithOutput("hostname", [])
    if (code == 0) {
        return firstToken(String.fromUtf8(stdout))
    }
    ""
}

func readArchitecture(): String {
    let fromEnvironment = readArchitectureFromEnvironment()
    if (fromEnvironment.size > 0) {
        return fromEnvironment
    }

    let fromCommand = readArchitectureFromCommand()
    if (fromCommand.size > 0) {
        return fromCommand
    }
    "unknown"
}

func readArchitectureFromEnvironment(): String {
    let fromEnv =
        getVariable("PROCESSOR_ARCHITECTURE") ??
        getVariable("HOSTTYPE") ??
        getVariable("MACHTYPE") ??
        getVariable("HOST_ARCH") ??
        ""
    if (fromEnv.size > 0) {
        return normalizeArchitecture(firstToken(fromEnv))
    }
    ""
}

@When[os == "Windows"]
func readArchitectureFromCommand(): String {
    let (code, stdout, _) = executeWithOutput("cmd", ["/C", "echo %PROCESSOR_ARCHITECTURE%"])
    if (code == 0) {
        return normalizeArchitecture(firstToken(String.fromUtf8(stdout)))
    }
    ""
}

@When[os == "Linux"]
func readArchitectureFromCommand(): String {
    let (code, stdout, _) = executeWithOutput("uname", ["-m"])
    if (code == 0) {
        return normalizeArchitecture(firstToken(String.fromUtf8(stdout)))
    }
    ""
}

@When[os == "macOS"]
func readArchitectureFromCommand(): String {
    let (code, stdout, _) = executeWithOutput("uname", ["-m"])
    if (code == 0) {
        return normalizeArchitecture(firstToken(String.fromUtf8(stdout)))
    }
    ""
}

func normalizeArchitecture(raw: String): String {
    let text = raw.trimAscii().toAsciiLower()
    match (text) {
        case "amd64" | "x86_64" => "x86_64"
        case "arm64" | "aarch64" => "aarch64"
        case "x86" | "i386" | "i686" => "x86"
        case "armv7" | "armv7l" => "armv7"
        case _ => text
    }
}

func firstToken(text: String): String {
    let re = Regex(#"\S+"#)
    let matches = re.findAll(text)
    if (matches.size > 0) {
        return matches[0].matchString()
    }
    ""
}

func nowTimestamp(): Int64 {
    DateTime.now().toUnixTimeStamp().toSeconds()
}
