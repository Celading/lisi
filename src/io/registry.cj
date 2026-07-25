package lisi.io

import std.collection.ArrayList

public func builtInIoBackends(): Array<IoBackendDescriptor> {
    [
        IoBackendDescriptor(
            stableDefaultIoProviderId(),
            ["std-fs", "blocking", "default"],
            IoProviderState.Stable,
            true,
            "cross-platform",
            [IoOperation.Read, IoOperation.Write, IoOperation.Flush, IoOperation.Close],
            64 * 1024,
            ["CURRENT_STABLE_DEFAULT", "BLOCKING", "NO_NATIVE_PROMOTION_CLAIM"]
        ),
        IoBackendDescriptor(
            "native-platform-experimental",
            ["native", "platform-native"],
            IoProviderState.Experimental,
            false,
            "platform-probe-required",
            [
                IoOperation.Read,
                IoOperation.Write,
                IoOperation.Flush,
                IoOperation.Close,
                IoOperation.Cancel,
                IoOperation.Timeout,
                IoOperation.FileToSocket
            ],
            64 * 1024,
            ["EXPERIMENTAL", "NOT_PRODUCTION_VERIFIED", "EXPLICIT_OPT_IN_REQUIRED"]
        )
    ]
}

public func validateIoRegistry(descriptors: Array<IoBackendDescriptor>): Array<String> {
    let errors = ArrayList<String>()
    var stableDefaultCount: Int64 = 0

    for (index in 0..descriptors.size) {
        let descriptor = descriptors[index]
        let providerId = normalizeIoProviderName(descriptor.providerId)
        if (providerId.size == 0) {
            errors.add("EMPTY_PROVIDER_ID")
        }
        if (descriptor.defaultBufferLimit <= 0) {
            errors.add("${providerId}:INVALID_DEFAULT_BUFFER_LIMIT")
        }
        if (descriptor.stableDefault) {
            stableDefaultCount += 1
            if (descriptor.state != IoProviderState.Stable) {
                errors.add("${providerId}:DEFAULT_MUST_BE_STABLE")
            }
            if (providerId != stableDefaultIoProviderId()) {
                errors.add("${providerId}:UNEXPECTED_STABLE_DEFAULT_ID")
            }
        }

        for (otherIndex in (index + 1)..descriptors.size) {
            let other = descriptors[otherIndex]
            if (providerId == normalizeIoProviderName(other.providerId)) {
                errors.add("${providerId}:DUPLICATE_PROVIDER_ID")
            }
        }

        for (aliasIndex in 0..descriptor.aliases.size) {
            let alias = descriptor.aliases[aliasIndex]
            let normalizedAlias = normalizeIoProviderName(alias)
            if (normalizedAlias.size == 0) {
                errors.add("${providerId}:EMPTY_ALIAS")
                continue
            }
            if (normalizedAlias == providerId) {
                errors.add("${providerId}:ALIAS_EQUALS_PROVIDER_ID")
            }
            if (ioAliasAppearsEarlierInDescriptor(descriptor.aliases, aliasIndex, normalizedAlias)) {
                errors.add("${normalizedAlias}:DUPLICATE_ALIAS")
            }
            if (ioAliasAppearsElsewhere(descriptors, index, normalizedAlias)) {
                errors.add("${normalizedAlias}:DUPLICATE_ALIAS")
            }
        }
    }

    if (stableDefaultCount != 1) {
        errors.add("STABLE_DEFAULT_COUNT:${stableDefaultCount}")
    }
    errors.toArray()
}

public func ioDescriptorSupports(
    descriptor: IoBackendDescriptor,
    operation: IoOperation
): Bool {
    for (candidate in descriptor.capabilities) {
        if (candidate == operation) {
            return true
        }
    }
    false
}

public func resolveIoProviderAlias(
    raw: String,
    descriptors!: Array<IoBackendDescriptor> = builtInIoBackends()
): ?String {
    let normalized = normalizeIoProviderName(raw)
    if (normalized.size == 0) {
        return None
    }
    for (descriptor in descriptors) {
        if (normalizeIoProviderName(descriptor.providerId) == normalized) {
            return Some(descriptor.providerId)
        }
        for (alias in descriptor.aliases) {
            if (normalizeIoProviderName(alias) == normalized) {
                return Some(descriptor.providerId)
            }
        }
    }
    None
}

public func selectIoBackend(policy: IoPolicy): IoSelectionDecision {
    selectIoBackend(policy, builtInIoBackends())
}

public func selectIoBackend(
    policy: IoPolicy,
    descriptors: Array<IoBackendDescriptor>
): IoSelectionDecision {
    let registryErrors = validateIoRegistry(descriptors)
    if (registryErrors.size > 0) {
        return unsupportedIoSelection(["REGISTRY_INVALID:${registryErrors[0]}"])
    }
    if (policy.maxBufferedBytes < 0) {
        return unsupportedIoSelection(["POLICY_INVALID:NEGATIVE_MAX_BUFFER_LIMIT"])
    }

    let blocked = ArrayList<String>()
    let preferredRaw = normalizeIoProviderName(policy.preferredProvider)
    let preferredId = resolveIoProviderAlias(policy.preferredProvider, descriptors: descriptors)
    if (preferredRaw.size > 0 && preferredId.isNone()) {
        blocked.add("${preferredRaw}:UNKNOWN_PROVIDER")
    }

    let ordered = orderIoDescriptors(descriptors, preferredId)
    for (descriptor in ordered) {
        if (descriptor.state == IoProviderState.Unavailable) {
            blocked.add("${descriptor.providerId}:PROVIDER_UNAVAILABLE")
            continue
        }
        if (descriptor.state == IoProviderState.Experimental && !policy.allowExperimental) {
            blocked.add("${descriptor.providerId}:EXPERIMENTAL_DISABLED")
            continue
        }
        if (let Some(operation) <- firstMissingIoOperation(descriptor, policy.requiredOperations)) {
            blocked.add("${descriptor.providerId}:UNSUPPORTED_${operation.toString()}")
            continue
        }

        let selectedByPreference = match (preferredId) {
            case Some(value) => value == descriptor.providerId
            case None => false
        }
        let selectionClass = if (descriptor.state == IoProviderState.Experimental) {
            IoSelectionClass.ExperimentalNotProductionVerified
        } else if (descriptor.stableDefault && !selectedByPreference) {
            IoSelectionClass.StableDefault
        } else {
            IoSelectionClass.StableExplicit
        }
        let reason = if (selectedByPreference) {
            "preferred_provider"
        } else if (descriptor.stableDefault && blocked.size > 0) {
            "fallback_to_stable_default"
        } else if (descriptor.stableDefault) {
            "stable_default"
        } else {
            "first_supported_provider"
        }
        return IoSelectionDecision(
            descriptor.providerId,
            descriptor.state,
            selectionClass,
            reason,
            ioFallbackChain(descriptor, descriptors),
            blocked.toArray(),
            effectiveIoBufferLimit(descriptor.defaultBufferLimit, policy.maxBufferedBytes)
        )
    }

    unsupportedIoSelection(blocked.toArray())
}

func normalizeIoProviderName(raw: String): String {
    raw.trimAscii().toAsciiLower()
}

func ioAliasAppearsElsewhere(
    descriptors: Array<IoBackendDescriptor>,
    ownerIndex: Int64,
    alias: String
): Bool {
    for (index in 0..descriptors.size) {
        let descriptor = descriptors[index]
        if (index != ownerIndex && normalizeIoProviderName(descriptor.providerId) == alias) {
            return true
        }
        for (candidate in descriptor.aliases) {
            if (index != ownerIndex && normalizeIoProviderName(candidate) == alias) {
                return true
            }
        }
    }
    false
}

func ioAliasAppearsEarlierInDescriptor(
    aliases: Array<String>,
    currentIndex: Int64,
    alias: String
): Bool {
    for (index in 0..currentIndex) {
        if (normalizeIoProviderName(aliases[index]) == alias) {
            return true
        }
    }
    false
}

func orderIoDescriptors(
    descriptors: Array<IoBackendDescriptor>,
    preferredId: ?String
): Array<IoBackendDescriptor> {
    let ordered = ArrayList<IoBackendDescriptor>()
    if (let Some(target) <- preferredId) {
        for (descriptor in descriptors) {
            if (descriptor.providerId == target) {
                appendIoDescriptorIfMissing(ordered, descriptor)
            }
        }
    }
    for (descriptor in descriptors) {
        if (descriptor.stableDefault) {
            appendIoDescriptorIfMissing(ordered, descriptor)
        }
    }
    for (descriptor in descriptors) {
        appendIoDescriptorIfMissing(ordered, descriptor)
    }
    ordered.toArray()
}

func appendIoDescriptorIfMissing(
    target: ArrayList<IoBackendDescriptor>,
    descriptor: IoBackendDescriptor
): Unit {
    for (existing in target) {
        if (existing.providerId == descriptor.providerId) {
            return
        }
    }
    target.add(descriptor)
}

func firstMissingIoOperation(
    descriptor: IoBackendDescriptor,
    required: Array<IoOperation>
): ?IoOperation {
    for (operation in required) {
        if (!ioDescriptorSupports(descriptor, operation)) {
            return Some(operation)
        }
    }
    None
}

func ioFallbackChain(
    selected: IoBackendDescriptor,
    descriptors: Array<IoBackendDescriptor>
): Array<String> {
    if (selected.state != IoProviderState.Experimental) {
        return []
    }
    let chain = ArrayList<String>()
    for (descriptor in descriptors) {
        if (descriptor.stableDefault && descriptor.state == IoProviderState.Stable) {
            chain.add(descriptor.providerId)
        }
    }
    chain.toArray()
}

func effectiveIoBufferLimit(providerLimit: Int64, requestedLimit: Int64): Int64 {
    if (requestedLimit <= 0 || providerLimit <= requestedLimit) {
        return providerLimit
    }
    requestedLimit
}

func unsupportedIoSelection(blocked: Array<String>): IoSelectionDecision {
    IoSelectionDecision(
        "",
        IoProviderState.Unavailable,
        IoSelectionClass.Unsupported,
        "unsupported_policy",
        [],
        blocked,
        0
    )
}
