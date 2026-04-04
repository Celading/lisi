# lisi runtime 集成示例

下面这个示例展示的是 `lisi.runtime` 在 v1 中的预期形态：`lisi` 只提供通用模型与接口，真正的重启规则仍由应用自己实现。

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

使用建议：

- 业务恢复策略继续保留在应用侧的 `RestartPolicy`
- `lisi.runtime` 只用于共享通用接口与模型
- 不要给 `FatalEvent` 增加产品私有字段
