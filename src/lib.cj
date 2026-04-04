package lisi

import lisi.logger.{ConsoleHandler, Level, Logger}
import lisi.net.getNetworkInfo as nativeGetNetworkInfo
import lisi.net.TlsTool.TlsTool as NativeTlsTool

/// Stable root-level network snapshot exposed to service applications.
public struct NetworkInfo {
    public let ips: Array<String>
    public let gateway: ?String
    public let dns: Array<String>

    public init(ips: Array<String>, gateway: ?String, dns: Array<String>) {
        this.ips = ips
        this.gateway = gateway
        this.dns = dns
    }
}

/// Lightweight TLS readiness profile for callers that should not depend on stdx TLS types.
public struct TlsProfile {
    public let enabled: Bool
    public let certLength: Int64
    public let keyLength: Int64
    public let alpn: String

    public init(enabled: Bool, certLength: Int64, keyLength: Int64, alpn: String) {
        this.enabled = enabled
        this.certLength = certLength
        this.keyLength = keyLength
        this.alpn = alpn
    }
}

func emitCompatLog(level: Level, message: String): Unit {
    let logger = Logger(name: "lisi.compat")
    logger.addHandler(ConsoleHandler(minLevel: Level.Trace))
    match (level) {
        case Level.Trace => logger.trace("lisi", message)
        case Level.Debug => logger.debug("lisi", message)
        case Level.Info => logger.info("lisi", message)
        case Level.Warn => logger.warn("lisi", message)
        case Level.Err => logger.error("lisi", message)
        case Level.Fatal => logger.fatal("lisi", message)
    }
}

public class ServiceLogger {
    public static func trace(message: String): Unit {
        emitCompatLog(Level.Trace, message)
    }

    public static func debug(message: String): Unit {
        emitCompatLog(Level.Debug, message)
    }

    public static func info(message: String): Unit {
        emitCompatLog(Level.Info, message)
    }

    public static func warn(message: String): Unit {
        emitCompatLog(Level.Warn, message)
    }

    public static func error(message: String): Unit {
        emitCompatLog(Level.Err, message)
    }

    public static func fatal(message: String): Unit {
        emitCompatLog(Level.Fatal, message)
    }
}

/// Best-effort compatibility wrapper over `lisi.net.getNetworkInfo()`.
/// Empty arrays or `None` indicate the platform probe could not discover data.
public func getNetworkInfo(): NetworkInfo {
    let info = nativeGetNetworkInfo()
    NetworkInfo(info.ips, info.gateway, info.dns)
}

/// Root compatibility helper that keeps the public return type stable as `TlsProfile`.
/// When both PEM strings are non-empty it delegates validation/materialization to `lisi.net.TlsTool`.
/// Lower-level TLS parsing failures are intentionally allowed to surface to the caller.
public func loadTlsServerConfigForHttp2(certPem: String, keyPem: String): TlsProfile {
    let enabled = certPem.size > 0 && keyPem.size > 0
    if (enabled) {
        let _ = NativeTlsTool.loadTlsServerConfigForHttp2(certPem, keyPem)
    }
    TlsProfile(enabled, certPem.size, keyPem.size, "h2,http/1.1")
}
