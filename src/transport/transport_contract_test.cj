package lisi.transport

import std.unittest.*
import std.unittest.testmacro.*

@Test
public class TransportContractTestSuite {
    @TestCase
    public func testStableDefaultPathSelectedByDefault(): Unit {
        let request = BackendSelectionRequest("client", "https", false, false, true, "", false, 0, "")
        let decision = selectBackend(request)

        @Assert(decision.selectedBackend, "stdx-default")
        @Assert(decision.publicPath, "stable-default")
        @Assert(decision.riskLevel, "low")
    }

    @TestCase
    public func testExperimentalCandidateNeedsOptIn(): Unit {
        let request = BackendSelectionRequest(
            "client",
            "https",
            true,
            false,
            true,
            "jinguissl-provider-candidate",
            false,
            0,
            ""
        )
        let decision = selectBackend(request)

        @Assert(decision.selectedBackend, "stdx-default")
        @Assert(decision.selectedReason, "fallback_to_stable_default")
        @Assert(decision.blockedCandidates.size, 1)
        @Assert(decision.blockedCandidates[0], "jinguissl-provider-candidate:EXPERIMENTAL_DISABLED")
    }

    @TestCase
    public func testExperimentalCandidateCanBeSelectedForClient(): Unit {
        let request = BackendSelectionRequest(
            "client",
            "https",
            true,
            true,
            true,
            "jinguissl-provider-candidate",
            true,
            0,
            "api.example.com"
        )
        let decision = selectBackend(request)

        @Assert(decision.selectedBackend, "jinguissl-provider-candidate")
        @Assert(decision.publicPath, "experimental-only")
        @Assert(decision.fallbackChain.size, 1)
        @Assert(decision.fallbackChain[0], "stdx-default")
    }

    @TestCase
    public func testServerAttachPlanKeepsPrecheckOnlyBoundary(): Unit {
        let request = BackendSelectionRequest(
            "server",
            "https",
            false,
            false,
            true,
            "",
            true,
            0,
            "gateway.example.com"
        )
        let decision = BackendSelectionDecision(
            ["jinguissl-provider-candidate", "stdx-default"],
            "jinguissl-provider-candidate",
            "preferred_backend_hint",
            ["stdx-default"],
            [],
            "medium",
            "experimental-only",
            []
        )
        let plan = buildTlsAttachPlan(request, decision)

        @Assert(plan.tlsEnabled, true)
        @Assert(plan.providerId, "jinguissl")
        @Assert(plan.canFallback, true)
        @Assert(plan.fallbackReason, "PRECHECK_ONLY:return_to_stable_default")
    }

    @TestCase
    public func testProviderUnavailableFallsBackToStableDefault(): Unit {
        let record = decideFallback("jinguissl-provider-candidate", "PROVIDER_UNAVAILABLE", "TLS_ATTACH")

        @Assert(record.toBackend, "stdx-default")
        @Assert(record.safeToRetry, true)
        @Assert(record.requestReplayRequired, false)
        @Assert(record.finalOutcome, "FALLBACK_TO_STABLE_DEFAULT")
    }

    @TestCase
    public func testTlsVerifyErrorDoesNotAutoFallback(): Unit {
        let record = decideFallback("jinguissl-provider-candidate", "TLS_VERIFY_ERROR", "HANDSHAKE")

        @Assert(record.toBackend, "")
        @Assert(record.safeToRetry, false)
        @Assert(record.finalOutcome, "NO_AUTO_FALLBACK")
    }
}
