package lisi.io

import std.unittest.*
import std.unittest.testmacro.*

@Test
public class IoProviderContractTestSuite {
    @TestCase
    public func testBuiltInRegistryFreezesStableDefaultAndAliases(): Unit {
        let descriptors = builtInIoBackends()
        @Assert(ioProviderContractVersion(), "1")
        @Assert(validateIoRegistry(descriptors).size, 0)
        @Assert(resolveIoProviderAlias("default", descriptors: descriptors) ?? "", "std-fs-blocking")
        @Assert(resolveIoProviderAlias("native", descriptors: descriptors) ?? "", "native-platform-experimental")

        let decision = selectIoBackend(IoPolicy("", false, [IoOperation.Read], 32 * 1024), descriptors)
        @Assert(decision.providerId, "std-fs-blocking")
        @Assert(decision.providerState, IoProviderState.Stable)
        @Assert(decision.selectionClass, IoSelectionClass.StableDefault)
        @Assert(decision.effectiveBufferLimit, 32 * 1024)
    }

    @TestCase
    public func testExperimentalProviderRequiresOptInAndNeverClaimsProductionVerification(): Unit {
        let blocked = selectIoBackend(IoPolicy("native", false, [IoOperation.Read], 0))
        @Assert(blocked.providerId, "std-fs-blocking")
        @Assert(blocked.selectedReason, "fallback_to_stable_default")
        assertIoStringArrayContains(
            blocked.blockedCandidates,
            "native-platform-experimental:EXPERIMENTAL_DISABLED"
        )

        let selected = selectIoBackend(
            IoPolicy(
                "native",
                true,
                [IoOperation.Read, IoOperation.Cancel, IoOperation.Timeout],
                0
            )
        )
        @Assert(selected.providerId, "native-platform-experimental")
        @Assert(selected.providerState, IoProviderState.Experimental)
        @Assert(selected.selectionClass, IoSelectionClass.ExperimentalNotProductionVerified)
        @Assert(selected.fallbackChain.size, 1)
        @Assert(selected.fallbackChain[0], "std-fs-blocking")
    }

    @TestCase
    public func testRegistryRejectsMultipleDefaultsAndDuplicateAliases(): Unit {
        let invalid = [
            IoBackendDescriptor(
                "std-fs-blocking",
                ["shared"],
                IoProviderState.Stable,
                true,
                "cross-platform",
                [IoOperation.Read],
                4096,
                []
            ),
            IoBackendDescriptor(
                "other",
                ["shared"],
                IoProviderState.Experimental,
                true,
                "test",
                [IoOperation.Read],
                4096,
                []
            )
        ]
        let errors = validateIoRegistry(invalid)
        assertIoStringArrayContains(errors, "other:DEFAULT_MUST_BE_STABLE")
        assertIoStringArrayContains(errors, "other:UNEXPECTED_STABLE_DEFAULT_ID")
        assertIoStringArrayContains(errors, "shared:DUPLICATE_ALIAS")
        assertIoStringArrayContains(errors, "STABLE_DEFAULT_COUNT:2")

        let repeatedAlias = [
            IoBackendDescriptor(
                "std-fs-blocking",
                ["same", "SAME"],
                IoProviderState.Stable,
                true,
                "test",
                [IoOperation.Read],
                4096,
                []
            )
        ]
        assertIoStringArrayContains(validateIoRegistry(repeatedAlias), "same:DUPLICATE_ALIAS")
    }

    @TestCase
    public func testSelectionRejectsNegativeBufferLimit(): Unit {
        let decision = selectIoBackend(IoPolicy("", false, [IoOperation.Read], -1))
        @Assert(decision.selectionClass, IoSelectionClass.Unsupported)
        @Assert(decision.selectedReason, "unsupported_policy")
        assertIoStringArrayContains(
            decision.blockedCandidates,
            "POLICY_INVALID:NEGATIVE_MAX_BUFFER_LIMIT"
        )
    }

    @TestCase
    public func testReadProgressDistinguishesPartialNoProgressAndEof(): Unit {
        @Assert(validateIoReadResult(IoReadResult(4, IoProgressState.Progress), 8).isNone(), true)
        @Assert(validateIoReadResult(IoReadResult(0, IoProgressState.NoProgress), 8).isNone(), true)
        @Assert(validateIoReadResult(IoReadResult(0, IoProgressState.Eof), 8).isNone(), true)

        assertIoFailureKind(
            validateIoReadResult(IoReadResult(0, IoProgressState.Progress), 8),
            IoFailureKind.InvalidProgress
        )
        assertIoFailureKind(
            validateIoReadResult(IoReadResult(9, IoProgressState.Progress), 8),
            IoFailureKind.InvalidProgress
        )
        assertIoFailureKind(
            validateIoReadResult(IoReadResult(1, IoProgressState.Eof), 8),
            IoFailureKind.InvalidProgress
        )
    }

    @TestCase
    public func testWriteProgressRejectsEofAndZeroByteSuccess(): Unit {
        @Assert(validateIoWriteResult(IoWriteResult(3, IoProgressState.Progress), 8).isNone(), true)
        @Assert(validateIoWriteResult(IoWriteResult(0, IoProgressState.NoProgress), 8).isNone(), true)
        assertIoFailureKind(
            validateIoWriteResult(IoWriteResult(0, IoProgressState.Progress), 8),
            IoFailureKind.InvalidProgress
        )
        assertIoFailureKind(
            validateIoWriteResult(IoWriteResult(0, IoProgressState.Eof), 8),
            IoFailureKind.InvalidProgress
        )
    }

    @TestCase
    public func testBoundedBufferAndPressureUseLowWatermarkHysteresis(): Unit {
        let policy = IoBufferPolicy(1024, 768, 256)
        @Assert(validateIoBufferPolicy(policy).isNone(), true)
        @Assert(nextIoPressureState(IoPressureState.Open, 767, policy), IoPressureState.Open)
        @Assert(nextIoPressureState(IoPressureState.Open, 768, policy), IoPressureState.PauseProducer)
        @Assert(
            nextIoPressureState(IoPressureState.PauseProducer, 300, policy),
            IoPressureState.PauseProducer
        )
        @Assert(nextIoPressureState(IoPressureState.PauseProducer, 256, policy), IoPressureState.Open)
        @Assert(nextIoPressureState(IoPressureState.Open, 1024, policy), IoPressureState.Saturated)
        assertIoFailureKind(enforceIoBufferLimit(900, 200, policy), IoFailureKind.BufferLimitExceeded)
    }

    @TestCase
    public func testCancellationPrecedesTimeoutAndBackendErrorsStayTyped(): Unit {
        assertIoFailureKind(
            ioOperationPreflight(IoOperation.Read, IoOperationContext(true, true)),
            IoFailureKind.Cancelled
        )
        assertIoFailureKind(
            ioOperationPreflight(IoOperation.Write, IoOperationContext(false, true)),
            IoFailureKind.Timeout
        )
        @Assert(
            mapIoBackendFailure(IoOperation.Write, "socket_closed", "closed").kind,
            IoFailureKind.Closed
        )
        @Assert(
            mapIoBackendFailure(IoOperation.Flush, "not_supported", "unsupported").kind,
            IoFailureKind.UnsupportedOperation
        )
    }

    @TestCase
    public func testNoProgressGuardBoundsRetryAndResetsAfterProgress(): Unit {
        let guard = IoNoProgressGuard(IoProgressBudget(2))
        @Assert(guard.observe(IoOperation.Read, IoProgressState.NoProgress).isNone(), true)
        @Assert(guard.observe(IoOperation.Read, IoProgressState.NoProgress).isNone(), true)
        assertIoFailureKind(
            guard.observe(IoOperation.Read, IoProgressState.NoProgress),
            IoFailureKind.NoProgressLimitExceeded
        )
        @Assert(guard.observe(IoOperation.Read, IoProgressState.Progress).isNone(), true)
        @Assert(guard.count(), 0)
    }

    @TestCase
    public func testCloseGuardMakesDoubleCloseObservableAndIdempotent(): Unit {
        let guard = IoCloseGuard(IoCloseSemantics.AdapterOwnedIdempotent)
        @Assert(guard.isClosed(), false)
        let first = spawn {guard.close()}
        let second = spawn {guard.close()}
        let outcomes = [first.get(Duration.second), second.get(Duration.second)]
        var closedNowCount: Int64 = 0
        var alreadyClosedCount: Int64 = 0
        for (outcome in outcomes) {
            if (outcome == IoCloseOutcome.ClosedNow) {
                closedNowCount += 1
            } else if (outcome == IoCloseOutcome.AlreadyClosed) {
                alreadyClosedCount += 1
            }
        }
        @Assert(closedNowCount, 1)
        @Assert(alreadyClosedCount, 1)
        @Assert(guard.isClosed(), true)
        @Assert(guard.close(), IoCloseOutcome.AlreadyClosed)
    }

    @TestCase
    public func testUnsupportedOperationsAndFlushRemainExplicit(): Unit {
        let stable = builtInIoBackends()[0]
        assertIoFailureKind(
            requireIoOperation(stable, IoOperation.Cancel),
            IoFailureKind.UnsupportedOperation
        )
        @Assert(requireIoOperation(stable, IoOperation.Flush).isNone(), true)
        @Assert(validateIoFlushResult(IoFlushResult(IoFlushState.Flushed)).isNone(), true)
        assertIoFailureKind(
            validateIoFlushResult(IoFlushResult(IoFlushState.Unsupported)),
            IoFailureKind.UnsupportedOperation
        )
    }

    @TestCase
    public func testSourceAndSinkInterfacesCarryTypedTurns(): Unit {
        let source = IoContractTestSource()
        let target = Array<UInt8>(4, repeat: 0)
        let cancelled = source.read(target, 0, 1, IoOperationContext(true, false))
        assertIoFailureKind(cancelled.failure, IoFailureKind.Cancelled)
        @Assert(validateIoReadTurn(cancelled, 1).isNone(), true)

        let first = source.read(target, 0, 1, IoOperationContext(false, false))
        @Assert(validateIoReadTurn(first, 1).isNone(), true)
        @Assert(first.result?.bytesRead ?? 0, 1)
        @Assert(target[0], UInt8(0x61))
        let eof = source.read(target, 0, 1, IoOperationContext(false, false))
        @Assert(eof.result?.state ?? IoProgressState.Progress, IoProgressState.Eof)

        let sink = IoContractTestSink()
        let write = sink.write([UInt8(1), UInt8(2), UInt8(3)], 0, 3, IoOperationContext(false, false))
        @Assert(validateIoWriteTurn(write, 3).isNone(), true)
        @Assert(write.result?.bytesWritten ?? 0, 2)
        @Assert(validateIoFlushTurn(sink.flush(IoOperationContext(false, false))).isNone(), true)

        @Assert(source.close().outcome ?? IoCloseOutcome.AlreadyClosed, IoCloseOutcome.ClosedNow)
        @Assert(source.close().outcome ?? IoCloseOutcome.ClosedNow, IoCloseOutcome.AlreadyClosed)
        @Assert(sink.close().outcome ?? IoCloseOutcome.AlreadyClosed, IoCloseOutcome.ClosedNow)

        assertIoFailureKind(
            validateIoReadTurn(IoReadTurn(None, None), 1),
            IoFailureKind.InvalidInput
        )
        assertIoFailureKind(
            validateIoCloseTurn(
                IoCloseTurn(
                    Some(IoCloseOutcome.ClosedNow),
                    Some(mapIoBackendFailure(IoOperation.Close, "closed", "close failed"))
                )
            ),
            IoFailureKind.InvalidInput
        )
    }
}

class IoContractTestSource <: IoByteSource {
    let closeGuard = IoCloseGuard(IoCloseSemantics.AdapterOwnedIdempotent)
    var emitted = false

    public func read(
        target: Array<UInt8>,
        offset: Int64,
        length: Int64,
        context: IoOperationContext
    ): IoReadTurn {
        if (let Some(failure) <- ioOperationPreflight(IoOperation.Read, context)) {
            return ioReadFailure(failure)
        }
        if (emitted) {
            return ioReadSuccess(IoReadResult(0, IoProgressState.Eof))
        }
        if (offset < 0 || length <= 0 || offset >= target.size) {
            return ioReadFailure(
                IoContractFailure(
                    IoFailureKind.InvalidInput,
                    IoOperation.Read,
                    "invalid target range",
                    false
                )
            )
        }
        target[offset] = UInt8(0x61)
        emitted = true
        ioReadSuccess(IoReadResult(1, IoProgressState.Progress))
    }

    public func closeSemantics(): IoCloseSemantics {
        closeGuard.semantics
    }

    public func close(): IoCloseTurn {
        ioCloseSuccess(closeGuard.close())
    }
}

class IoContractTestSink <: IoByteSink {
    let closeGuard = IoCloseGuard(IoCloseSemantics.CallerOwnedIdempotent)

    public func write(
        source: Array<UInt8>,
        offset: Int64,
        length: Int64,
        context: IoOperationContext
    ): IoWriteTurn {
        if (let Some(failure) <- ioOperationPreflight(IoOperation.Write, context)) {
            return ioWriteFailure(failure)
        }
        if (closeGuard.isClosed()) {
            return ioWriteFailure(mapIoBackendFailure(IoOperation.Write, "closed", "sink closed"))
        }
        if (offset < 0 || length <= 0 || offset > source.size - length) {
            return ioWriteFailure(
                IoContractFailure(
                    IoFailureKind.InvalidInput,
                    IoOperation.Write,
                    "invalid source range",
                    false
                )
            )
        }
        let accepted = if (length > 2) {
            2
        } else {
            length
        }
        ioWriteSuccess(IoWriteResult(accepted, IoProgressState.Progress))
    }

    public func flush(context: IoOperationContext): IoFlushTurn {
        if (let Some(failure) <- ioOperationPreflight(IoOperation.Flush, context)) {
            return ioFlushFailure(failure)
        }
        ioFlushSuccess(IoFlushResult(IoFlushState.Flushed))
    }

    public func closeSemantics(): IoCloseSemantics {
        closeGuard.semantics
    }

    public func close(): IoCloseTurn {
        ioCloseSuccess(closeGuard.close())
    }
}

func assertIoFailureKind(failure: ?IoContractFailure, expected: IoFailureKind): Unit {
    if (let Some(actual) <- failure) {
        @Assert(actual.kind, expected)
    } else {
        @Fail("expected an IO contract failure")
    }
}

func assertIoStringArrayContains(values: Array<String>, expected: String): Unit {
    for (value in values) {
        if (value == expected) {
            return
        }
    }
    @Fail("expected array to contain ${expected}")
}
