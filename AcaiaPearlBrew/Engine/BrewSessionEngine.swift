import Foundation

/// Lifecycle phase of a guided pour-over brew session.
public enum BrewPhase: Equatable, Sendable {
    /// Ready to start; not actively tracking a pour.
    case idle
    /// Auto-tare requested; waiting for the scale to settle near 0 g and detect the first pour.
    case armed
    /// Actively brewing and tracking live weight against scaled pour stages.
    case brewing
    /// Brew timer paused by the user.
    case paused
    /// Recipe duration and target weight completed.
    case completed
}

/// Real-time coaching instruction shown on the brew banner.
public enum PourGuidance: Equatable, Sendable {
    case readyToStart
    case waitingForFirstPour(thresholdGrams: Double)
    case pourToTarget(stageName: String, remainingGrams: Double, targetGrams: Double)
    case slowDownNearTarget(stageName: String, remainingGrams: Double, targetGrams: Double)
    case holdUntilNextStage(stageName: String, nextStageName: String?, secondsRemaining: TimeInterval)
    case drawdown(secondsRemaining: TimeInterval)
    case paused
    case finished(finalWeightGrams: Double, totalTimeSeconds: TimeInterval)
}

/// Discrete milestone events emitted once per transition so UI / haptics can react crisply.
public enum BrewCue: Equatable, Sendable {
    case autoStarted
    case approachingStageTarget(stageIndex: Int)
    case stageTargetReached(stageIndex: Int)
    case nextStageCountdown(secondsRemaining: Int)
    case stageStarted(stageIndex: Int)
    case brewCompleted
}

/// Configuration knobs for auto-start and target tolerances.
public struct BrewEngineConfig: Equatable, Sendable {
    /// Grams above baseline required to trigger auto-start when armed.
    public var autoStartThresholdGrams: Double
    /// Consecutive readings above `autoStartThresholdGrams` required to avoid false bumps.
    public var autoStartConsecutiveSamples: Int
    /// Maximum weight considered "settled near zero" after tare before arming pour detection.
    public var tareSettleToleranceGrams: Double
    /// How many grams before a stage target to trigger the "approaching" cue.
    public var approachWarningGrams: Double
    /// Tolerance within which a stage target weight counts as reached.
    public var targetReachedToleranceGrams: Double

    public init(
        autoStartThresholdGrams: Double = 1.5,
        autoStartConsecutiveSamples: Int = 2,
        tareSettleToleranceGrams: Double = 0.8,
        approachWarningGrams: Double = 5.0,
        targetReachedToleranceGrams: Double = 1.0
    ) {
        self.autoStartThresholdGrams = max(0.5, autoStartThresholdGrams)
        self.autoStartConsecutiveSamples = max(1, autoStartConsecutiveSamples)
        self.tareSettleToleranceGrams = max(0.2, tareSettleToleranceGrams)
        self.approachWarningGrams = max(1.0, approachWarningGrams)
        self.targetReachedToleranceGrams = max(0.2, targetReachedToleranceGrams)
    }
}

/// Deterministic, hardware-independent state machine driving guided pour-over brews.
public struct BrewSessionEngine: Sendable {
    public private(set) var phase: BrewPhase = .idle
    public private(set) var scaledStages: [ScaledPourStage]
    public private(set) var config: BrewEngineConfig

    public private(set) var elapsedSeconds: TimeInterval = 0
    public private(set) var currentWeightGrams: Double = 0
    public private(set) var flowRateGramsPerSecond: Double = 0

    /// Whether the scale has settled near zero since entering `.armed`.
    public private(set) var isTareSettled: Bool = false

    private var flowEstimator = FlowRateEstimator()
    private var armedConsecutivePourSamples: Int = 0
    private var armedSinceTimestamp: TimeInterval?

    // Cue deduplication state
    private var activeStageIndex: Int = 0
    private var approachedStages: Set<Int> = []
    private var reachedStages: Set<Int> = []
    private var lastCountdownFiredKey: String?

    public init(
        scaledStages: [ScaledPourStage],
        config: BrewEngineConfig = BrewEngineConfig()
    ) {
        self.scaledStages = scaledStages
        self.config = config
    }

    // MARK: - Derived State

    public var totalTargetWaterGrams: Double {
        scaledStages.map(\.cumulativeTargetGrams).max() ?? 0
    }

    public var totalRecipeDurationSeconds: TimeInterval {
        scaledStages.last?.endTimeSeconds ?? 0
    }

    /// The stage active at the current elapsed brew time.
    public var activeStage: ScaledPourStage? {
        guard !scaledStages.isEmpty else { return nil }
        let idx = min(max(activeStageIndex, 0), scaledStages.count - 1)
        return scaledStages[idx]
    }

    /// The upcoming stage after `activeStage`, if any.
    public var nextStage: ScaledPourStage? {
        guard let current = activeStage, current.index + 1 < scaledStages.count else {
            return nil
        }
        return scaledStages[current.index + 1]
    }

    /// Overall water progress (0.0 ... 1.0).
    public var overallWaterProgress: Double {
        guard totalTargetWaterGrams > 0 else { return 0 }
        return min(max(currentWeightGrams / totalTargetWaterGrams, 0), 1)
    }

    /// Water progress within the currently active stage (0.0 ... 1.0).
    public var activeStageWaterProgress: Double {
        guard let stage = activeStage else { return 0 }
        if !stage.stage.kind.addsWater || stage.stageWaterGrams <= 0 {
            let duration = stage.stage.durationSeconds
            guard duration > 0 else { return 1 }
            let intoStage = max(0, elapsedSeconds - stage.startTimeSeconds)
            return min(intoStage / duration, 1)
        }
        let stageStartWeight = stage.cumulativeTargetGrams - stage.stageWaterGrams
        let pouredInStage = max(0, currentWeightGrams - stageStartWeight)
        return min(pouredInStage / stage.stageWaterGrams, 1)
    }

    /// Seconds remaining until the active stage ends (and the next stage begins).
    public var secondsRemainingInActiveStage: TimeInterval {
        guard let stage = activeStage else { return 0 }
        return max(0, stage.endTimeSeconds - elapsedSeconds)
    }

    /// Current coaching instruction for the UI.
    public var guidance: PourGuidance {
        switch phase {
        case .idle:
            return .readyToStart
        case .armed:
            return .waitingForFirstPour(thresholdGrams: config.autoStartThresholdGrams)
        case .paused:
            return .paused
        case .completed:
            return .finished(finalWeightGrams: currentWeightGrams, totalTimeSeconds: elapsedSeconds)
        case .brewing:
            guard let stage = activeStage else {
                return .drawdown(secondsRemaining: 0)
            }
            if !stage.stage.kind.addsWater {
                return .drawdown(secondsRemaining: secondsRemainingInActiveStage)
            }
            let remainingGrams = stage.cumulativeTargetGrams - currentWeightGrams
            if remainingGrams <= config.targetReachedToleranceGrams {
                return .holdUntilNextStage(
                    stageName: stage.stage.name,
                    nextStageName: nextStage?.stage.name,
                    secondsRemaining: secondsRemainingInActiveStage
                )
            } else if remainingGrams <= config.approachWarningGrams {
                return .slowDownNearTarget(
                    stageName: stage.stage.name,
                    remainingGrams: remainingGrams,
                    targetGrams: stage.cumulativeTargetGrams
                )
            } else {
                return .pourToTarget(
                    stageName: stage.stage.name,
                    remainingGrams: remainingGrams,
                    targetGrams: stage.cumulativeTargetGrams
                )
            }
        }
    }

    // MARK: - Commands

    /// Replaces the recipe stages (only allowed when idle or completed; resets metrics if idle).
    public mutating func updateStages(_ stages: [ScaledPourStage]) {
        scaledStages = stages
        if phase == .idle {
            activeStageIndex = 0
        }
    }

    /// Updates auto-start and cue configuration.
    public mutating func updateConfig(_ newConfig: BrewEngineConfig) {
        config = newConfig
    }

    /// Arms the engine after auto-tare so the first detected pour automatically starts the timer.
    public mutating func armForAutoStart(at timestamp: TimeInterval) {
        resetProgressCounters()
        phase = .armed
        isTareSettled = false
        armedConsecutivePourSamples = 0
        armedSinceTimestamp = timestamp
    }

    /// Immediately starts brewing (manual start or override while armed).
    @discardableResult
    public mutating func startImmediately() -> [BrewCue] {
        resetProgressCounters()
        phase = .brewing
        return scaledStages.isEmpty ? [] : [.stageStarted(stageIndex: 0)]
    }

    /// Pauses an active brew.
    public mutating func pause() {
        guard phase == .brewing else { return }
        phase = .paused
    }

    /// Resumes a paused brew.
    public mutating func resume() {
        guard phase == .paused else { return }
        phase = .brewing
    }

    /// Marks the brew completed manually (for example if drawdown finished early).
    @discardableResult
    public mutating func finishBrew() -> [BrewCue] {
        guard phase == .brewing || phase == .paused else { return [] }
        phase = .completed
        return [.brewCompleted]
    }

    /// Resets back to `.idle`.
    public mutating func reset() {
        resetProgressCounters()
        phase = .idle
        isTareSettled = false
        armedConsecutivePourSamples = 0
        armedSinceTimestamp = nil
    }

    /// Call after an explicit user tare so the flow estimator clears any sudden step discontinuity.
    public mutating func didTare() {
        flowEstimator.reset()
        flowRateGramsPerSecond = 0
    }

    // MARK: - Live Telemetry Ingestion

    /// Processes a new weight sample (in grams) from the scale and returns any newly triggered cues.
    @discardableResult
    public mutating func processWeight(grams: Double, at timestamp: TimeInterval) -> [BrewCue] {
        currentWeightGrams = grams
        flowRateGramsPerSecond = flowEstimator.record(grams: grams, at: timestamp)

        switch phase {
        case .armed:
            return evaluateAutoStart(grams: grams, timestamp: timestamp)
        case .brewing:
            return evaluateWeightCues(grams: grams)
        case .idle, .paused, .completed:
            return []
        }
    }

    /// Advances the brew clock by `deltaSeconds` while `.brewing` and returns any time-based cues.
    @discardableResult
    public mutating func advanceTime(by deltaSeconds: TimeInterval) -> [BrewCue] {
        guard phase == .brewing, deltaSeconds > 0 else { return [] }
        elapsedSeconds += deltaSeconds
        return evaluateTimeCues()
    }

    // MARK: - Private Evaluation

    private mutating func resetProgressCounters() {
        elapsedSeconds = 0
        flowEstimator.reset()
        flowRateGramsPerSecond = 0
        activeStageIndex = 0
        approachedStages.removeAll()
        reachedStages.removeAll()
        lastCountdownFiredKey = nil
    }

    private mutating func evaluateAutoStart(grams: Double, timestamp: TimeInterval) -> [BrewCue] {
        // Wait for the scale to report near-zero after tare (or after a 1.5 s fallback window if already zeroed).
        if !isTareSettled {
            let elapsedArmed = armedSinceTimestamp.map { timestamp - $0 } ?? 0
            if abs(grams) <= config.tareSettleToleranceGrams || elapsedArmed >= 1.5 {
                isTareSettled = true
            } else {
                return []
            }
        }

        if grams >= config.autoStartThresholdGrams {
            armedConsecutivePourSamples += 1
            if armedConsecutivePourSamples >= config.autoStartConsecutiveSamples {
                phase = .brewing
                elapsedSeconds = 0
                activeStageIndex = 0
                var cues: [BrewCue] = [.autoStarted]
                if !scaledStages.isEmpty {
                    cues.append(.stageStarted(stageIndex: 0))
                }
                cues.append(contentsOf: evaluateWeightCues(grams: grams))
                return cues
            }
        } else {
            armedConsecutivePourSamples = 0
        }

        return []
    }

    private mutating func evaluateWeightCues(grams: Double) -> [BrewCue] {
        guard let stage = activeStage, stage.stage.kind.addsWater else {
            return []
        }

        var cues: [BrewCue] = []
        let remaining = stage.cumulativeTargetGrams - grams

        if remaining <= config.targetReachedToleranceGrams {
            if !reachedStages.contains(stage.index) {
                reachedStages.insert(stage.index)
                approachedStages.insert(stage.index)
                cues.append(.stageTargetReached(stageIndex: stage.index))
            }
        } else if remaining <= config.approachWarningGrams {
            if !approachedStages.contains(stage.index) {
                approachedStages.insert(stage.index)
                cues.append(.approachingStageTarget(stageIndex: stage.index))
            }
        }

        return cues
    }

    private mutating func evaluateTimeCues() -> [BrewCue] {
        guard !scaledStages.isEmpty else { return [] }
        var cues: [BrewCue] = []

        // Check if we reached total brew time (and final target weight is reached or time exceeded).
        if elapsedSeconds >= totalRecipeDurationSeconds {
            phase = .completed
            activeStageIndex = scaledStages.count - 1
            cues.append(.brewCompleted)
            return cues
        }

        // Determine which stage corresponds to current elapsedSeconds.
        let newIndex = scaledStages.firstIndex(where: { elapsedSeconds < $0.endTimeSeconds })
            ?? (scaledStages.count - 1)

        if newIndex != activeStageIndex {
            activeStageIndex = newIndex
            cues.append(.stageStarted(stageIndex: newIndex))
            cues.append(contentsOf: evaluateWeightCues(grams: currentWeightGrams))
        } else if let current = activeStage, current.index + 1 < scaledStages.count {
            // Fire 3-2-1 countdown cues right before the next pour stage begins.
            let remaining = current.endTimeSeconds - elapsedSeconds
            let wholeSeconds = Int(ceil(remaining))
            if (1...3).contains(wholeSeconds) && remaining <= 3.05 {
                let key = "\(current.index)-\(wholeSeconds)"
                if lastCountdownFiredKey != key {
                    lastCountdownFiredKey = key
                    cues.append(.nextStageCountdown(secondsRemaining: wholeSeconds))
                }
            }
        }

        return cues
    }
}
