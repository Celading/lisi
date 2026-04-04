# lisi Runtime Integration Example

This example shows the intended v1 shape for `lisi.runtime`: `lisi` provides generic models and interfaces, while the application still owns the real restart policy.

```cj
import lisi.runtime.{FatalEvent, GuardAction, GuardDecision, RestartPolicy, ServiceGuard, ServiceRuntimeFacade}

class AppRestartPolicy <: RestartPolicy {
    public func decide(event: FatalEvent): GuardDecision {
        match (event.category) {
            case "listener_bind_failed" => GuardDecision(GuardAction.Restart, "port can likely be rebound")
            case "config_invalid" => GuardDecision(GuardAction.Escalate, "operator fix required")
            case _ => GuardDecision(GuardAction.Observe, "record and report first")
        }
    }
}

class AppServiceGuard <: ServiceGuard {
    let policy: RestartPolicy

    init(policy: RestartPolicy) {
        this.policy = policy
    }

    public func evaluate(event: FatalEvent): GuardDecision {
        policy.decide(event)
    }
}

class AppRuntimeFacade <: ServiceRuntimeFacade {
    let guard: ServiceGuard

    init(guard: ServiceGuard) {
        this.guard = guard
    }

    public func buildFatalEvent(category: String, message: String, detail: String, source: String): FatalEvent {
        FatalEvent("example-service", category, message, detail, source, 0)
    }

    public func evaluateFatal(event: FatalEvent): GuardDecision {
        guard.evaluate(event)
    }
}
```

Guidance:

- keep business restart policy in the app-owned `RestartPolicy`
- use `lisi.runtime` only for generic models and interfaces
- do not add product-private fields to `FatalEvent`
