package lisi.runtime

import std.unittest.*
import std.unittest.testmacro.*

@Test
public class RuntimeSmokeTestSuite {
    @TestCase
    public func testRuntimeInterfacesCanBeImplemented(): Unit {
        let facade = ExampleRuntimeFacade()
        let event = facade.buildFatalEvent("listener_bind_failed", "bind failed", "port busy", "bootstrap")
        let decision = facade.evaluateFatal(event)

        @Assert(event.serviceName, "coreplayer-gateway")
        @Assert(event.category, "listener_bind_failed")
        @Assert(decision.action, GuardAction.Restart)
        @Assert(decision.reason, "policy:listener_bind_failed")
    }
}

class ExampleRestartPolicy <: RestartPolicy {
    public func decide(event: FatalEvent): GuardDecision {
        GuardDecision(GuardAction.Restart, "policy:${event.category}")
    }
}

class ExampleServiceGuard <: ServiceGuard {
    let policy: RestartPolicy

    init(policy: RestartPolicy) {
        this.policy = policy
    }

    public func evaluate(event: FatalEvent): GuardDecision {
        policy.decide(event)
    }
}

class ExampleRuntimeFacade <: ServiceRuntimeFacade {
    let guard: ServiceGuard

    init() {
        this.guard = ExampleServiceGuard(ExampleRestartPolicy())
    }

    public func buildFatalEvent(category: String, message: String, detail: String, source: String): FatalEvent {
        FatalEvent("coreplayer-gateway", category, message, detail, source, 123)
    }

    public func evaluateFatal(event: FatalEvent): GuardDecision {
        guard.evaluate(event)
    }
}
