package lisi.io

import std.sync.Mutex

public func validateIoReadResult(
    result: IoReadResult,
    requestedBytes: Int64
): ?IoContractFailure {
    if (requestedBytes <= 0) {
        return Some(ioInvalidInputFailure(IoOperation.Read, "requested bytes must be positive"))
    }
    if (result.bytesRead < 0 || result.bytesRead > requestedBytes) {
        return Some(ioInvalidProgressFailure(IoOperation.Read, "read progress exceeds request bounds"))
    }
    match (result.state) {
        case IoProgressState.Progress =>
            if (result.bytesRead == 0) {
                return Some(ioInvalidProgressFailure(IoOperation.Read, "zero-byte read must be no-progress or EOF"))
            }
        case IoProgressState.NoProgress =>
            if (result.bytesRead != 0) {
                return Some(ioInvalidProgressFailure(IoOperation.Read, "no-progress read cannot carry bytes"))
            }
        case IoProgressState.Eof =>
            if (result.bytesRead != 0) {
                return Some(ioInvalidProgressFailure(IoOperation.Read, "EOF must follow the final progress turn"))
            }
    }
    None
}

public func validateIoWriteResult(
    result: IoWriteResult,
    requestedBytes: Int64
): ?IoContractFailure {
    if (requestedBytes <= 0) {
        return Some(ioInvalidInputFailure(IoOperation.Write, "requested bytes must be positive"))
    }
    if (result.bytesWritten < 0 || result.bytesWritten > requestedBytes) {
        return Some(ioInvalidProgressFailure(IoOperation.Write, "write progress exceeds request bounds"))
    }
    match (result.state) {
        case IoProgressState.Progress =>
            if (result.bytesWritten == 0) {
                return Some(ioInvalidProgressFailure(IoOperation.Write, "zero-byte write must be no-progress"))
            }
        case IoProgressState.NoProgress =>
            if (result.bytesWritten != 0) {
                return Some(ioInvalidProgressFailure(IoOperation.Write, "no-progress write cannot consume bytes"))
            }
        case IoProgressState.Eof => return Some(ioInvalidProgressFailure(IoOperation.Write, "write cannot report EOF"))
    }
    None
}

public func validateIoFlushResult(result: IoFlushResult): ?IoContractFailure {
    match (result.state) {
        case IoFlushState.Flushed => None
        case IoFlushState.NoProgress => None
        case IoFlushState.Unsupported => Some(
            IoContractFailure(
                IoFailureKind.UnsupportedOperation,
                IoOperation.Flush,
                "provider does not support flush",
                false
            )
        )
    }
}

public func validateIoReadTurn(turn: IoReadTurn, requestedBytes: Int64): ?IoContractFailure {
    if (let Some(failure) <- validateIoTurnShape(turn.result.isSome(), turn.failure.isSome(), IoOperation.Read)) {
        return Some(failure)
    }
    if (let Some(result) <- turn.result) {
        return validateIoReadResult(result, requestedBytes)
    }
    None
}

public func validateIoWriteTurn(turn: IoWriteTurn, requestedBytes: Int64): ?IoContractFailure {
    if (let Some(failure) <- validateIoTurnShape(turn.result.isSome(), turn.failure.isSome(), IoOperation.Write)) {
        return Some(failure)
    }
    if (let Some(result) <- turn.result) {
        return validateIoWriteResult(result, requestedBytes)
    }
    None
}

public func validateIoFlushTurn(turn: IoFlushTurn): ?IoContractFailure {
    if (let Some(failure) <- validateIoTurnShape(turn.result.isSome(), turn.failure.isSome(), IoOperation.Flush)) {
        return Some(failure)
    }
    if (let Some(result) <- turn.result) {
        return validateIoFlushResult(result)
    }
    None
}

public func validateIoCloseTurn(turn: IoCloseTurn): ?IoContractFailure {
    validateIoTurnShape(turn.outcome.isSome(), turn.failure.isSome(), IoOperation.Close)
}

public func ioReadSuccess(result: IoReadResult): IoReadTurn {
    IoReadTurn(Some(result), None)
}

public func ioReadFailure(failure: IoContractFailure): IoReadTurn {
    IoReadTurn(None, Some(failure))
}

public func ioWriteSuccess(result: IoWriteResult): IoWriteTurn {
    IoWriteTurn(Some(result), None)
}

public func ioWriteFailure(failure: IoContractFailure): IoWriteTurn {
    IoWriteTurn(None, Some(failure))
}

public func ioFlushSuccess(result: IoFlushResult): IoFlushTurn {
    IoFlushTurn(Some(result), None)
}

public func ioFlushFailure(failure: IoContractFailure): IoFlushTurn {
    IoFlushTurn(None, Some(failure))
}

public func ioCloseSuccess(outcome: IoCloseOutcome): IoCloseTurn {
    IoCloseTurn(Some(outcome), None)
}

public func ioCloseFailure(failure: IoContractFailure): IoCloseTurn {
    IoCloseTurn(None, Some(failure))
}

public func validateIoBufferPolicy(policy: IoBufferPolicy): ?IoContractFailure {
    if (policy.maxBufferedBytes <= 0) {
        return Some(ioInvalidInputFailure(IoOperation.Write, "max buffer must be positive"))
    }
    if (policy.lowWatermarkBytes < 0) {
        return Some(ioInvalidInputFailure(IoOperation.Write, "low watermark cannot be negative"))
    }
    if (policy.highWatermarkBytes <= policy.lowWatermarkBytes) {
        return Some(ioInvalidInputFailure(IoOperation.Write, "high watermark must exceed low watermark"))
    }
    if (policy.highWatermarkBytes > policy.maxBufferedBytes) {
        return Some(ioInvalidInputFailure(IoOperation.Write, "high watermark cannot exceed max buffer"))
    }
    None
}

/// Pressure uses low-watermark hysteresis so a paused producer is not resumed too early.
public func nextIoPressureState(
    current: IoPressureState,
    bufferedBytes: Int64,
    policy: IoBufferPolicy
): IoPressureState {
    if (bufferedBytes >= policy.maxBufferedBytes) {
        return IoPressureState.Saturated
    }
    if (current != IoPressureState.Open && bufferedBytes > policy.lowWatermarkBytes) {
        return IoPressureState.PauseProducer
    }
    if (bufferedBytes >= policy.highWatermarkBytes) {
        return IoPressureState.PauseProducer
    }
    IoPressureState.Open
}

public func enforceIoBufferLimit(
    bufferedBytes: Int64,
    incomingBytes: Int64,
    policy: IoBufferPolicy
): ?IoContractFailure {
    if (bufferedBytes < 0 || incomingBytes < 0) {
        return Some(ioInvalidInputFailure(IoOperation.Write, "buffer sizes cannot be negative"))
    }
    if (incomingBytes > policy.maxBufferedBytes || bufferedBytes > policy.maxBufferedBytes - incomingBytes) {
        return Some(
            IoContractFailure(
                IoFailureKind.BufferLimitExceeded,
                IoOperation.Write,
                "incoming bytes exceed the bounded buffer policy",
                false
            )
        )
    }
    None
}

/// Cancellation wins over timeout when both signals are already visible.
public func ioOperationPreflight(
    operation: IoOperation,
    context: IoOperationContext
): ?IoContractFailure {
    if (context.cancellationRequested) {
        return Some(
            IoContractFailure(
                IoFailureKind.Cancelled,
                operation,
                "operation cancelled before backend progress",
                false
            )
        )
    }
    if (context.timeoutExpired) {
        return Some(
            IoContractFailure(
                IoFailureKind.Timeout,
                operation,
                "operation deadline expired before backend progress",
                true
            )
        )
    }
    None
}

public func requireIoOperation(
    descriptor: IoBackendDescriptor,
    operation: IoOperation
): ?IoContractFailure {
    if (ioDescriptorSupports(descriptor, operation)) {
        return None
    }
    Some(
        IoContractFailure(
            IoFailureKind.UnsupportedOperation,
            operation,
            "provider ${descriptor.providerId} does not declare ${operation.toString()}",
            false
        )
    )
}

public func mapIoBackendFailure(
    operation: IoOperation,
    backendCode: String,
    message: String
): IoContractFailure {
    let normalized = backendCode.trimAscii().toAsciiUpper()
    if (normalized == "CANCELLED" || normalized == "CANCELED") {
        return IoContractFailure(IoFailureKind.Cancelled, operation, message, false)
    }
    if (normalized == "TIMEOUT" || normalized == "TIMED_OUT") {
        return IoContractFailure(IoFailureKind.Timeout, operation, message, true)
    }
    if (normalized == "CLOSED" || normalized == "SOCKET_CLOSED") {
        return IoContractFailure(IoFailureKind.Closed, operation, message, false)
    }
    if (normalized == "UNSUPPORTED" || normalized == "NOT_SUPPORTED") {
        return IoContractFailure(IoFailureKind.UnsupportedOperation, operation, message, false)
    }
    IoContractFailure(IoFailureKind.BackendFailure, operation, message, false)
}

public class IoNoProgressGuard {
    public let budget: IoProgressBudget
    private let mutex = Mutex()
    private var consecutiveNoProgress: Int64 = 0

    public init(budget: IoProgressBudget) {
        this.budget = budget
    }

    public func count(): Int64 {
        synchronized(mutex) {
            consecutiveNoProgress
        }
    }

    public func observe(
        operation: IoOperation,
        state: IoProgressState
    ): ?IoContractFailure {
        synchronized(mutex) {
            if (budget.maxConsecutiveNoProgress <= 0) {
                return Some(ioInvalidInputFailure(operation, "no-progress budget must be positive"))
            }
            if (state != IoProgressState.NoProgress) {
                consecutiveNoProgress = 0
                return None
            }
            consecutiveNoProgress += 1
            if (consecutiveNoProgress > budget.maxConsecutiveNoProgress) {
                return Some(
                    IoContractFailure(
                        IoFailureKind.NoProgressLimitExceeded,
                        operation,
                        "provider exceeded the consecutive no-progress budget",
                        false
                    )
                )
            }
            None
        }
    }
}

func ioInvalidInputFailure(operation: IoOperation, message: String): IoContractFailure {
    IoContractFailure(IoFailureKind.InvalidInput, operation, message, false)
}

func ioInvalidProgressFailure(operation: IoOperation, message: String): IoContractFailure {
    IoContractFailure(IoFailureKind.InvalidProgress, operation, message, false)
}

func validateIoTurnShape(
    hasResult: Bool,
    hasFailure: Bool,
    operation: IoOperation
): ?IoContractFailure {
    if (hasResult == hasFailure) {
        return Some(
            ioInvalidInputFailure(
                operation,
                "IO turn must carry exactly one result or failure"
            )
        )
    }
    None
}
