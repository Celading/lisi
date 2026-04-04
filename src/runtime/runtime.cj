package lisi.runtime

/// Generic service fatal event model.
/// This type intentionally avoids product-specific media or framework fields.
public struct FatalEvent {
    public let serviceName: String
    public let category: String
    public let message: String
    public let detail: String
    public let source: String
    public let timestamp: Int64

    public init(
        serviceName: String,
        category: String,
        message: String,
        detail: String,
        source: String,
        timestamp: Int64
    ) {
        this.serviceName = serviceName
        this.category = category
        this.message = message
        this.detail = detail
        this.source = source
        this.timestamp = timestamp
    }
}

/// Abstract actions a service guard may decide after receiving a fatal event.
public enum GuardAction <: Equatable<GuardAction> & ToString {
    | Ignore
    | Observe
    | Restart
    | Shutdown
    | Escalate

    public operator func ==(right: GuardAction): Bool {
        ordinalValue() == right.ordinalValue()
    }

    public operator func !=(right: GuardAction): Bool {
        !(this == right)
    }

    public func ordinalValue(): Int64 {
        match (this) {
            case Ignore => 0
            case Observe => 1
            case Restart => 2
            case Shutdown => 3
            case Escalate => 4
        }
    }

    public func toString(): String {
        match (this) {
            case Ignore => "IGNORE"
            case Observe => "OBSERVE"
            case Restart => "RESTART"
            case Shutdown => "SHUTDOWN"
            case Escalate => "ESCALATE"
        }
    }
}

/// Generic guard result. This model only communicates intent and reason.
public struct GuardDecision {
    public let action: GuardAction
    public let reason: String

    public init(action: GuardAction, reason: String) {
        this.action = action
        this.reason = reason
    }
}

/// Restart policy decides what action should be taken for a fatal event.
public interface RestartPolicy {
    func decide(event: FatalEvent): GuardDecision
}

/// Service guard consumes fatal events and returns an abstract decision.
public interface ServiceGuard {
    func evaluate(event: FatalEvent): GuardDecision
}

/// Facade used by upper-layer services to classify fatal events and ask a guard for a decision.
public interface ServiceRuntimeFacade {
    func buildFatalEvent(category: String, message: String, detail: String, source: String): FatalEvent
    func evaluateFatal(event: FatalEvent): GuardDecision
}
