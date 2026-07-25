package lisi.io

import std.sync.Mutex

/// Provider maturity is separate from whether a caller explicitly selected it.
public enum IoProviderState <: Equatable<IoProviderState> & ToString {
    | Stable
    | Experimental
    | Unavailable

    public operator func ==(right: IoProviderState): Bool {
        ordinalValue() == right.ordinalValue()
    }

    public operator func !=(right: IoProviderState): Bool {
        !(this == right)
    }

    public func ordinalValue(): Int64 {
        match (this) {
            case Stable => 0
            case Experimental => 1
            case Unavailable => 2
        }
    }

    public func toString(): String {
        match (this) {
            case Stable => "STABLE"
            case Experimental => "EXPERIMENTAL"
            case Unavailable => "UNAVAILABLE"
        }
    }
}

/// Operations are declared independently from one concrete backend API.
public enum IoOperation <: Equatable<IoOperation> & ToString {
    | Read
    | Write
    | Flush
    | Close
    | Cancel
    | Timeout
    | Seek
    | FileToSocket

    public operator func ==(right: IoOperation): Bool {
        ordinalValue() == right.ordinalValue()
    }

    public operator func !=(right: IoOperation): Bool {
        !(this == right)
    }

    public func ordinalValue(): Int64 {
        match (this) {
            case Read => 0
            case Write => 1
            case Flush => 2
            case Close => 3
            case Cancel => 4
            case Timeout => 5
            case Seek => 6
            case FileToSocket => 7
        }
    }

    public func toString(): String {
        match (this) {
            case Read => "READ"
            case Write => "WRITE"
            case Flush => "FLUSH"
            case Close => "CLOSE"
            case Cancel => "CANCEL"
            case Timeout => "TIMEOUT"
            case Seek => "SEEK"
            case FileToSocket => "FILE_TO_SOCKET"
        }
    }
}

/// A zero-byte turn must be classified instead of being treated as progress.
public enum IoProgressState <: Equatable<IoProgressState> & ToString {
    | Progress
    | NoProgress
    | Eof

    public operator func ==(right: IoProgressState): Bool {
        ordinalValue() == right.ordinalValue()
    }

    public operator func !=(right: IoProgressState): Bool {
        !(this == right)
    }

    public func ordinalValue(): Int64 {
        match (this) {
            case Progress => 0
            case NoProgress => 1
            case Eof => 2
        }
    }

    public func toString(): String {
        match (this) {
            case Progress => "PROGRESS"
            case NoProgress => "NO_PROGRESS"
            case Eof => "EOF"
        }
    }
}

public enum IoFlushState <: Equatable<IoFlushState> & ToString {
    | Flushed
    | NoProgress
    | Unsupported

    public operator func ==(right: IoFlushState): Bool {
        ordinalValue() == right.ordinalValue()
    }

    public operator func !=(right: IoFlushState): Bool {
        !(this == right)
    }

    public func ordinalValue(): Int64 {
        match (this) {
            case Flushed => 0
            case NoProgress => 1
            case Unsupported => 2
        }
    }

    public func toString(): String {
        match (this) {
            case Flushed => "FLUSHED"
            case NoProgress => "NO_PROGRESS"
            case Unsupported => "UNSUPPORTED"
        }
    }
}

public enum IoPressureState <: Equatable<IoPressureState> & ToString {
    | Open
    | PauseProducer
    | Saturated

    public operator func ==(right: IoPressureState): Bool {
        ordinalValue() == right.ordinalValue()
    }

    public operator func !=(right: IoPressureState): Bool {
        !(this == right)
    }

    public func ordinalValue(): Int64 {
        match (this) {
            case Open => 0
            case PauseProducer => 1
            case Saturated => 2
        }
    }

    public func toString(): String {
        match (this) {
            case Open => "OPEN"
            case PauseProducer => "PAUSE_PRODUCER"
            case Saturated => "SATURATED"
        }
    }
}

public enum IoFailureKind <: Equatable<IoFailureKind> & ToString {
    | Cancelled
    | Timeout
    | Closed
    | UnsupportedOperation
    | InvalidInput
    | InvalidProgress
    | BufferLimitExceeded
    | NoProgressLimitExceeded
    | BackendFailure

    public operator func ==(right: IoFailureKind): Bool {
        ordinalValue() == right.ordinalValue()
    }

    public operator func !=(right: IoFailureKind): Bool {
        !(this == right)
    }

    public func ordinalValue(): Int64 {
        match (this) {
            case Cancelled => 0
            case Timeout => 1
            case Closed => 2
            case UnsupportedOperation => 3
            case InvalidInput => 4
            case InvalidProgress => 5
            case BufferLimitExceeded => 6
            case NoProgressLimitExceeded => 7
            case BackendFailure => 8
        }
    }

    public func toString(): String {
        match (this) {
            case Cancelled => "CANCELLED"
            case Timeout => "TIMEOUT"
            case Closed => "CLOSED"
            case UnsupportedOperation => "UNSUPPORTED_OPERATION"
            case InvalidInput => "INVALID_INPUT"
            case InvalidProgress => "INVALID_PROGRESS"
            case BufferLimitExceeded => "BUFFER_LIMIT_EXCEEDED"
            case NoProgressLimitExceeded => "NO_PROGRESS_LIMIT_EXCEEDED"
            case BackendFailure => "BACKEND_FAILURE"
        }
    }
}

public enum IoSelectionClass <: Equatable<IoSelectionClass> & ToString {
    | StableDefault
    | StableExplicit
    | ExperimentalNotProductionVerified
    | Unsupported

    public operator func ==(right: IoSelectionClass): Bool {
        ordinalValue() == right.ordinalValue()
    }

    public operator func !=(right: IoSelectionClass): Bool {
        !(this == right)
    }

    public func ordinalValue(): Int64 {
        match (this) {
            case StableDefault => 0
            case StableExplicit => 1
            case ExperimentalNotProductionVerified => 2
            case Unsupported => 3
        }
    }

    public func toString(): String {
        match (this) {
            case StableDefault => "STABLE_DEFAULT"
            case StableExplicit => "STABLE_EXPLICIT"
            case ExperimentalNotProductionVerified => "EXPERIMENTAL_NOT_PRODUCTION_VERIFIED"
            case Unsupported => "UNSUPPORTED"
        }
    }
}

public enum IoCloseSemantics <: Equatable<IoCloseSemantics> & ToString {
    | CallerOwnedIdempotent
    | AdapterOwnedIdempotent

    public operator func ==(right: IoCloseSemantics): Bool {
        ordinalValue() == right.ordinalValue()
    }

    public operator func !=(right: IoCloseSemantics): Bool {
        !(this == right)
    }

    public func ordinalValue(): Int64 {
        match (this) {
            case CallerOwnedIdempotent => 0
            case AdapterOwnedIdempotent => 1
        }
    }

    public func toString(): String {
        match (this) {
            case CallerOwnedIdempotent => "CALLER_OWNED_IDEMPOTENT"
            case AdapterOwnedIdempotent => "ADAPTER_OWNED_IDEMPOTENT"
        }
    }
}

public enum IoCloseOutcome <: Equatable<IoCloseOutcome> & ToString {
    | ClosedNow
    | AlreadyClosed

    public operator func ==(right: IoCloseOutcome): Bool {
        ordinalValue() == right.ordinalValue()
    }

    public operator func !=(right: IoCloseOutcome): Bool {
        !(this == right)
    }

    public func ordinalValue(): Int64 {
        match (this) {
            case ClosedNow => 0
            case AlreadyClosed => 1
        }
    }

    public func toString(): String {
        match (this) {
            case ClosedNow => "CLOSED_NOW"
            case AlreadyClosed => "ALREADY_CLOSED"
        }
    }
}

public struct IoBackendDescriptor {
    public let providerId: String
    public let aliases: Array<String>
    public let state: IoProviderState
    public let stableDefault: Bool
    public let platformScope: String
    public let capabilities: Array<IoOperation>
    public let defaultBufferLimit: Int64
    public let notes: Array<String>

    public init(
        providerId: String,
        aliases: Array<String>,
        state: IoProviderState,
        stableDefault: Bool,
        platformScope: String,
        capabilities: Array<IoOperation>,
        defaultBufferLimit: Int64,
        notes: Array<String>
    ) {
        this.providerId = providerId
        this.aliases = aliases
        this.state = state
        this.stableDefault = stableDefault
        this.platformScope = platformScope
        this.capabilities = capabilities
        this.defaultBufferLimit = defaultBufferLimit
        this.notes = notes
    }
}

public struct IoPolicy {
    public let preferredProvider: String
    public let allowExperimental: Bool
    public let requiredOperations: Array<IoOperation>
    public let maxBufferedBytes: Int64

    public init(
        preferredProvider: String,
        allowExperimental: Bool,
        requiredOperations: Array<IoOperation>,
        maxBufferedBytes: Int64
    ) {
        this.preferredProvider = preferredProvider
        this.allowExperimental = allowExperimental
        this.requiredOperations = requiredOperations
        this.maxBufferedBytes = maxBufferedBytes
    }
}

public struct IoSelectionDecision {
    public let providerId: String
    public let providerState: IoProviderState
    public let selectionClass: IoSelectionClass
    public let selectedReason: String
    public let fallbackChain: Array<String>
    public let blockedCandidates: Array<String>
    public let effectiveBufferLimit: Int64

    public init(
        providerId: String,
        providerState: IoProviderState,
        selectionClass: IoSelectionClass,
        selectedReason: String,
        fallbackChain: Array<String>,
        blockedCandidates: Array<String>,
        effectiveBufferLimit: Int64
    ) {
        this.providerId = providerId
        this.providerState = providerState
        this.selectionClass = selectionClass
        this.selectedReason = selectedReason
        this.fallbackChain = fallbackChain
        this.blockedCandidates = blockedCandidates
        this.effectiveBufferLimit = effectiveBufferLimit
    }
}

public struct IoReadResult {
    public let bytesRead: Int64
    public let state: IoProgressState

    public init(bytesRead: Int64, state: IoProgressState) {
        this.bytesRead = bytesRead
        this.state = state
    }
}

public struct IoWriteResult {
    public let bytesWritten: Int64
    public let state: IoProgressState

    public init(bytesWritten: Int64, state: IoProgressState) {
        this.bytesWritten = bytesWritten
        this.state = state
    }
}

public struct IoFlushResult {
    public let state: IoFlushState

    public init(state: IoFlushState) {
        this.state = state
    }
}

/// Exactly one of `result` and `failure` must be present.
public struct IoReadTurn {
    public let result: ?IoReadResult
    public let failure: ?IoContractFailure

    public init(result: ?IoReadResult, failure: ?IoContractFailure) {
        this.result = result
        this.failure = failure
    }
}

/// Exactly one of `result` and `failure` must be present.
public struct IoWriteTurn {
    public let result: ?IoWriteResult
    public let failure: ?IoContractFailure

    public init(result: ?IoWriteResult, failure: ?IoContractFailure) {
        this.result = result
        this.failure = failure
    }
}

/// Exactly one of `result` and `failure` must be present.
public struct IoFlushTurn {
    public let result: ?IoFlushResult
    public let failure: ?IoContractFailure

    public init(result: ?IoFlushResult, failure: ?IoContractFailure) {
        this.result = result
        this.failure = failure
    }
}

/// Close keeps idempotent outcome separate from backend close failure.
public struct IoCloseTurn {
    public let outcome: ?IoCloseOutcome
    public let failure: ?IoContractFailure

    public init(outcome: ?IoCloseOutcome, failure: ?IoContractFailure) {
        this.outcome = outcome
        this.failure = failure
    }
}

public struct IoOperationContext {
    public let cancellationRequested: Bool
    public let timeoutExpired: Bool

    public init(cancellationRequested: Bool, timeoutExpired: Bool) {
        this.cancellationRequested = cancellationRequested
        this.timeoutExpired = timeoutExpired
    }
}

public struct IoBufferPolicy {
    public let maxBufferedBytes: Int64
    public let highWatermarkBytes: Int64
    public let lowWatermarkBytes: Int64

    public init(maxBufferedBytes: Int64, highWatermarkBytes: Int64, lowWatermarkBytes: Int64) {
        this.maxBufferedBytes = maxBufferedBytes
        this.highWatermarkBytes = highWatermarkBytes
        this.lowWatermarkBytes = lowWatermarkBytes
    }
}

public struct IoProgressBudget {
    public let maxConsecutiveNoProgress: Int64

    public init(maxConsecutiveNoProgress: Int64) {
        this.maxConsecutiveNoProgress = maxConsecutiveNoProgress
    }
}

public struct IoContractFailure {
    public let kind: IoFailureKind
    public let operation: IoOperation
    public let message: String
    public let retryable: Bool

    public init(kind: IoFailureKind, operation: IoOperation, message: String, retryable: Bool) {
        this.kind = kind
        this.operation = operation
        this.message = message
        this.retryable = retryable
    }
}

/// Backend implementations may adapt native or std streams to this contract.
public interface IoByteSource {
    func read(
        target: Array<UInt8>,
        offset: Int64,
        length: Int64,
        context: IoOperationContext
    ): IoReadTurn

    func closeSemantics(): IoCloseSemantics

    func close(): IoCloseTurn
}

/// A zero-byte write must return `NoProgress`; it must never silently mean success.
public interface IoByteSink {
    func write(
        source: Array<UInt8>,
        offset: Int64,
        length: Int64,
        context: IoOperationContext
    ): IoWriteTurn

    func flush(context: IoOperationContext): IoFlushTurn

    func closeSemantics(): IoCloseSemantics

    func close(): IoCloseTurn
}

public class IoCloseGuard {
    public let semantics: IoCloseSemantics
    private let mutex = Mutex()
    private var closed: Bool = false

    public init(semantics: IoCloseSemantics) {
        this.semantics = semantics
    }

    public func isClosed(): Bool {
        synchronized(mutex) {
            closed
        }
    }

    public func close(): IoCloseOutcome {
        synchronized(mutex) {
            if (closed) {
                return IoCloseOutcome.AlreadyClosed
            }
            closed = true
            IoCloseOutcome.ClosedNow
        }
    }
}

public func ioProviderContractVersion(): String {
    "1"
}

public func stableDefaultIoProviderId(): String {
    "std-fs-blocking"
}
