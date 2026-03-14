package lisi.logger

import std.collection.ArrayList
import std.sync.Mutex
import std.time.DateTime

// ── Log Levels ──

public enum Level <: Equatable<Level> & ToString {
    | Trace
    | Debug
    | Info
    | Warn
    | Err
    | Fatal

    public operator func ==(right: Level): Bool {
        ordinalValue() == right.ordinalValue()
    }

    public operator func !=(right: Level): Bool {
        !(this == right)
    }

    public func ordinalValue(): Int64 {
        match (this) {
            case Trace => 0
            case Debug => 1
            case Info  => 2
            case Warn  => 3
            case Err   => 4
            case Fatal => 5
        }
    }

    public func isAtLeast(other: Level): Bool {
        ordinalValue() >= other.ordinalValue()
    }

    public func toString(): String {
        match (this) {
            case Trace => "TRACE"
            case Debug => "DEBUG"
            case Info  => "INFO"
            case Warn  => "WARN"
            case Err   => "ERROR"
            case Fatal => "FATAL"
        }
    }

    public func shortTag(): String {
        match (this) {
            case Trace => "T"
            case Debug => "D"
            case Info  => "I"
            case Warn  => "W"
            case Err   => "E"
            case Fatal => "F"
        }
    }
}

public func levelFromString(s: String): Level {
    match (s) {
        case "trace" | "TRACE" => Trace
        case "debug" | "DEBUG" => Debug
        case "info"  | "INFO"  => Info
        case "warn"  | "WARN"  => Warn
        case "error" | "ERROR" => Err
        case "fatal" | "FATAL" => Fatal
        case _ => Info
    }
}

// ── Log Record ──

public class Record {
    public let timestamp: Int64
    public let level: Level
    public let tag: String
    public let message: String
    public let detail: String
    public let source: String

    public init(
        level!: Level,
        tag!: String = "",
        message!: String,
        detail!: String = "",
        source!: String = ""
    ) {
        this.timestamp = DateTime.now().toUnixTimeStamp().toSeconds()
        this.level = level
        this.tag = tag
        this.message = message
        this.detail = detail
        this.source = source
    }

    public func formatted(): String {
        let lvl = level.shortTag()
        let tagPart = if (tag.size > 0) { "[${tag}] " } else { "" }
        let srcPart = if (source.size > 0) { " (${source})" } else { "" }
        let dtlPart = if (detail.size > 0) { " | ${detail}" } else { "" }
        "${timestamp} ${lvl} ${tagPart}${message}${dtlPart}${srcPart}"
    }
}

// ── Log Handler Interface ──
// 将来可拓展为 FileHandler、NetworkHandler、TaskerHandler 等

public interface Handler {
    func handle(record: Record): Unit
    func flush(): Unit
}

// ── Console Handler ──

public class ConsoleHandler <: Handler {
    var minLevel: Level = Info

    public init() {}

    public init(minLevel!: Level = Info) {
        this.minLevel = minLevel
    }

    public func handle(record: Record): Unit {
        if (record.level.isAtLeast(minLevel)) {
            println(record.formatted())
        }
    }

    public func flush(): Unit {}
}

// ── Memory Handler (可查询的内存日志) ──

public class MemoryHandler <: Handler {
    var records: ArrayList<Record> = ArrayList<Record>()
    let maxRecords: Int64
    let mutex: Mutex = Mutex()
    var minLevel: Level = Trace

    public init(maxRecords!: Int64 = 1000, minLevel!: Level = Trace) {
        this.maxRecords = maxRecords
        this.minLevel = minLevel
    }

    public func handle(record: Record): Unit {
        if (!record.level.isAtLeast(minLevel)) { return }
        synchronized(mutex) {
            records.add(record)
            while (records.size > maxRecords) {
                records.remove(at: 0)
            }
        }
    }

    public func flush(): Unit {}

    public func getRecords(limit: Int64): ArrayList<Record> {
        let result = ArrayList<Record>()
        synchronized(mutex) {
            var actualLimit = limit
            if (actualLimit <= 0 || actualLimit > records.size) {
                actualLimit = records.size
            }
            var i = records.size - 1
            while (i >= 0 && result.size < actualLimit) {
                result.add(records[i])
                i -= 1
            }
        }
        result
    }

    public func getRecordsByLevel(level: Level, limit: Int64): ArrayList<Record> {
        let result = ArrayList<Record>()
        synchronized(mutex) {
            var i = records.size - 1
            while (i >= 0 && result.size < limit) {
                if (records[i].level == level) {
                    result.add(records[i])
                }
                i -= 1
            }
        }
        result
    }

    public func getRecordsByTag(tag: String, limit: Int64): ArrayList<Record> {
        let result = ArrayList<Record>()
        synchronized(mutex) {
            var i = records.size - 1
            while (i >= 0 && result.size < limit) {
                if (records[i].tag == tag) {
                    result.add(records[i])
                }
                i -= 1
            }
        }
        result
    }

    public func clear(): Unit {
        synchronized(mutex) {
            records = ArrayList<Record>()
        }
    }

    public func count(): Int64 {
        synchronized(mutex) { records.size }
    }
}

// ── Logger ──

public class Logger {
    var handlers: ArrayList<Handler> = ArrayList<Handler>()
    let mutex: Mutex = Mutex()
    var enabled: Bool = true
    var minLevel: Level = Trace
    public let name: String

    public init(name!: String = "default") {
        this.name = name
    }

    public func addHandler(handler: Handler): Logger {
        synchronized(mutex) {
            handlers.add(handler)
        }
        this
    }

    public func setMinLevel(level: Level): Logger {
        synchronized(mutex) { minLevel = level }
        this
    }

    public func setEnabled(value: Bool): Unit {
        synchronized(mutex) { enabled = value }
    }

    public func isEnabled(): Bool {
        synchronized(mutex) { enabled }
    }

    func emit(record: Record): Unit {
        if (!enabled) { return }
        if (!record.level.isAtLeast(minLevel)) { return }
        synchronized(mutex) {
            for (h in handlers) {
                h.handle(record)
            }
        }
    }

    public func log(level: Level, tag: String, message: String,
                    detail!: String = "", source!: String = ""): Unit {
        emit(Record(level: level, tag: tag, message: message,
                    detail: detail, source: source))
    }

    public func trace(tag: String, message: String, detail!: String = "", source!: String = ""): Unit {
        log(Trace, tag, message, detail: detail, source: source)
    }

    public func debug(tag: String, message: String, detail!: String = "", source!: String = ""): Unit {
        log(Debug, tag, message, detail: detail, source: source)
    }

    public func info(tag: String, message: String, detail!: String = "", source!: String = ""): Unit {
        log(Info, tag, message, detail: detail, source: source)
    }

    public func warn(tag: String, message: String, detail!: String = "", source!: String = ""): Unit {
        log(Warn, tag, message, detail: detail, source: source)
    }

    public func error(tag: String, message: String, detail!: String = "", source!: String = ""): Unit {
        log(Err, tag, message, detail: detail, source: source)
    }

    public func fatal(tag: String, message: String, detail!: String = "", source!: String = ""): Unit {
        log(Fatal, tag, message, detail: detail, source: source)
    }

    public func flush(): Unit {
        synchronized(mutex) {
            for (h in handlers) {
                h.flush()
            }
        }
    }
}

// ── 便捷工厂方法 ──

public func createDefaultLogger(name!: String = "app", consoleLevel!: Level = Info,
                                memoryLimit!: Int64 = 1000): (Logger, MemoryHandler) {
    let logger = Logger(name: name)
    let memHandler = MemoryHandler(maxRecords: memoryLimit)
    logger.addHandler(ConsoleHandler(minLevel: consoleLevel))
    logger.addHandler(memHandler)
    (logger, memHandler)
}
