import Foundation
import Observation
#if canImport(UIKit)
import UIKit
#endif

/// Bridges `ScaleService`, `BrewSessionEngine`, `RecipeStore`, `AppSettings`, `BrewHistoryStore`,
/// and `HapticsService` into a single cohesive controller for the guided pour-over experience.
@MainActor
@Observable
public final class BrewCoordinator {
    public let scaleService: ScaleService
    public let recipeStore: RecipeStore
    public let settings: AppSettings
    @ObservationIgnored public let historyStore: BrewHistoryStore?
    @ObservationIgnored public let haptics: HapticsService
    @ObservationIgnored public let sound: SoundFeedbackService

    public private(set) var engine: BrewSessionEngine
    public private(set) var lastCueBannerText: String?
    /// Most recently persisted SwiftData record for the currently completed brew session.
    public private(set) var latestSavedRecord: BrewRecord?

    @ObservationIgnored private var clockTask: Task<Void, Never>?
    @ObservationIgnored private var lastTickTimestamp: TimeInterval?
    @ObservationIgnored private var activeBrewSamples: [BrewSamplePoint] = []
    @ObservationIgnored private var lastRecordedSampleElapsed: TimeInterval = -1
    @ObservationIgnored private var hasLoggedCurrentBrew: Bool = false

    public init(
        scaleService: ScaleService,
        recipeStore: RecipeStore,
        settings: AppSettings,
        historyStore: BrewHistoryStore? = nil,
        haptics: HapticsService = HapticsService(),
        sound: SoundFeedbackService = SoundFeedbackService()
    ) {
        self.scaleService = scaleService
        self.recipeStore = recipeStore
        self.settings = settings
        self.historyStore = historyStore
        self.haptics = haptics
        self.sound = sound
        self.engine = BrewSessionEngine(
            scaledStages: recipeStore.activeScaledStages,
            config: settings.engineConfig
        )

        self.scaleService.onWeightReading = { [weak self] grams, timestamp in
            self?.handleWeightReading(grams: grams, timestamp: timestamp)
        }
    }

    // MARK: - Convenience Derived Properties

    public var phase: BrewPhase { engine.phase }
    public var guidance: PourGuidance { engine.guidance }
    public var elapsedSeconds: TimeInterval { engine.elapsedSeconds }
    public var currentWeightGrams: Double { scaleService.isConnected ? scaleService.weightGrams : engine.currentWeightGrams }
    public var flowRateGramsPerSecond: Double { engine.flowRateGramsPerSecond }
    public var scaledStages: [ScaledPourStage] { engine.scaledStages }
    public var activeStage: ScaledPourStage? { engine.activeStage }
    public var nextStage: ScaledPourStage? { engine.nextStage }
    public var totalTargetWaterGrams: Double { engine.totalTargetWaterGrams }
    public var overallWaterProgress: Double { engine.overallWaterProgress }
    public var activeStageWaterProgress: Double { engine.activeStageWaterProgress }

    public var formattedElapsedTime: String {
        Self.formatTime(elapsedSeconds, includeTenths: true)
    }

    public static func formatTime(_ seconds: TimeInterval, includeTenths: Bool = false) -> String {
        let clamped = max(0, seconds)
        if includeTenths {
            let tenths = Int((clamped * 10.0).rounded(.down))
            let mins = tenths / 600
            let secs = (tenths / 10) % 60
            let frac = tenths % 10
            return String(format: "%d:%02d.%d", mins, secs, frac)
        } else {
            let total = Int(clamped.rounded())
            return String(format: "%d:%02d", total / 60, total % 60)
        }
    }

    // MARK: - Sync Recipe & Settings

    /// Syncs the active recipe's scaled stages and auto-start settings into the engine.
    public func syncRecipeAndSettings() {
        engine.updateConfig(settings.engineConfig)
        if engine.phase == .idle || engine.phase == .completed {
            engine.updateStages(recipeStore.activeScaledStages)
        }
    }

    /// Applies a saved brew record's recipe, dose, and ratio back to the active brew configuration.
    public func loadParameters(from record: BrewRecord) {
        let targetRecipeID: UUID? = {
            if let savedID = record.recipeID,
               recipeStore.recipes.contains(where: { $0.id == savedID }) {
                return savedID
            }
            return recipeStore.recipes.first(where: { $0.method == record.method })?.id
        }()

        recipeStore.applyBrewParameters(
            recipeID: targetRecipeID,
            doseGrams: max(1, record.doseGrams),
            ratio: max(1, record.targetRatio)
        )
        syncRecipeAndSettings()
    }

    // MARK: - Brew Lifecycle Controls

    /// Begins a guided brew:
    /// - If auto-start is enabled and a scale is connected: auto-tares, resets timer, and arms pour detection.
    /// - Otherwise starts immediately.
    public func startGuidedBrew() async {
        syncRecipeAndSettings()
        resetSessionRecordingState()
        lastCueBannerText = nil

        if settings.autoStartEnabled && scaleService.isConnected {
            await scaleService.tare()
            if settings.syncScaleTimer {
                await scaleService.resetTimer()
            }
            engine.didTare()
            engine.armForAutoStart(at: Date.timeIntervalSinceReferenceDate)
            haptics.playTap(enabled: settings.hapticsEnabled)
            updateScreenAwakeState()
        } else {
            await startBrewImmediately()
        }
    }

    /// Manually starts the brew immediately (also usable to override `.armed` without waiting for pour).
    public func startBrewImmediately() async {
        syncRecipeAndSettings()
        resetSessionRecordingState()
        if scaleService.isConnected {
            await scaleService.tare()
            engine.didTare()
            if settings.syncScaleTimer {
                await scaleService.resetAndStartTimer()
            }
        }
        let cues = engine.startImmediately()
        captureBrewSample(force: true)
        handleCues(cues)
        startClockLoop()
        updateScreenAwakeState()
    }

    /// Pauses an active brew and pauses the hardware scale timer if enabled.
    public func pauseBrew() async {
        guard engine.phase == .brewing else { return }
        engine.pause()
        stopClockLoop()
        if scaleService.isConnected && settings.syncScaleTimer {
            await scaleService.stopTimer()
        }
        haptics.playTap(enabled: settings.hapticsEnabled)
        updateScreenAwakeState()
    }

    /// Resumes a paused brew.
    public func resumeBrew() async {
        guard engine.phase == .paused else { return }
        engine.resume()
        if scaleService.isConnected && settings.syncScaleTimer {
            await scaleService.startTimer()
        }
        startClockLoop()
        haptics.playTap(enabled: settings.hapticsEnabled)
        updateScreenAwakeState()
    }

    /// Finishes the current brew immediately (for example if drawdown finishes early).
    public func finishBrewNow() async {
        stopClockLoop()
        let cues = engine.finishBrew()
        if scaleService.isConnected && settings.syncScaleTimer {
            await scaleService.stopTimer()
        }
        recordCompletedBrewIfNeeded()
        handleCues(cues)
        updateScreenAwakeState()
    }

    /// Resets the brew back to idle and resets the hardware scale timer if connected.
    public func resetBrew() async {
        stopClockLoop()
        engine.reset()
        engine.updateStages(recipeStore.activeScaledStages)
        resetSessionRecordingState()
        lastCueBannerText = nil
        if scaleService.isConnected && settings.syncScaleTimer {
            await scaleService.stopTimer()
            await scaleService.resetTimer()
        }
        haptics.playTap(enabled: settings.hapticsEnabled)
        updateScreenAwakeState()
    }

    /// Sends a manual tare to the scale and resets flow-rate smoothing.
    public func tareScale() async {
        await scaleService.tare()
        engine.didTare()
        haptics.playTap(enabled: settings.hapticsEnabled)
    }

    // MARK: - Telemetry & Clock

    private func handleWeightReading(grams: Double, timestamp: TimeInterval) {
        let previousPhase = engine.phase
        let cues = engine.processWeight(grams: grams, at: timestamp)

        if previousPhase == .armed && engine.phase == .brewing {
            captureBrewSample(force: true)
            startClockLoop()
            if scaleService.isConnected && settings.syncScaleTimer {
                Task { [weak self] in
                    await self?.scaleService.startTimer()
                }
            }
        }

        handleCues(cues)
    }

    private func startClockLoop() {
        stopClockLoop()
        lastTickTimestamp = Date.timeIntervalSinceReferenceDate

        clockTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                guard !Task.isCancelled, let self else { return }
                let now = Date.timeIntervalSinceReferenceDate
                let delta = max(0, now - (self.lastTickTimestamp ?? now))
                self.lastTickTimestamp = now

                let cues = self.engine.advanceTime(by: delta)
                self.captureBrewSample(force: false)
                self.handleCues(cues)

                if self.engine.phase == .completed {
                    if self.scaleService.isConnected && self.settings.syncScaleTimer {
                        await self.scaleService.stopTimer()
                    }
                    self.recordCompletedBrewIfNeeded()
                    self.stopClockLoop()
                    self.updateScreenAwakeState()
                    return
                }
            }
        }
    }

    private func stopClockLoop() {
        clockTask?.cancel()
        clockTask = nil
        lastTickTimestamp = nil
    }

    // MARK: - SwiftData Brew History Logging

    private func resetSessionRecordingState() {
        latestSavedRecord = nil
        activeBrewSamples = []
        lastRecordedSampleElapsed = -1
        hasLoggedCurrentBrew = false
    }

    private func captureBrewSample(force: Bool) {
        guard engine.phase == .brewing || force else { return }
        guard activeBrewSamples.count < 600 else { return }

        let elapsed = engine.elapsedSeconds
        if !force && (elapsed - lastRecordedSampleElapsed) < 1.0 {
            return
        }

        lastRecordedSampleElapsed = elapsed
        activeBrewSamples.append(
            BrewSamplePoint(
                elapsedSeconds: elapsed,
                weightGrams: max(0, currentWeightGrams),
                flowRateGramsPerSecond: max(0, flowRateGramsPerSecond)
            )
        )
    }

    private func recordCompletedBrewIfNeeded() {
        guard !hasLoggedCurrentBrew else { return }
        hasLoggedCurrentBrew = true

        // Ensure the final weight/time point is captured in the pour curve.
        if activeBrewSamples.last?.elapsedSeconds != engine.elapsedSeconds {
            captureBrewSample(force: true)
        }

        guard let historyStore else { return }
        let recipe = recipeStore.selectedRecipe
        let draft = CompletedBrewDraft(
            brewedAt: Date(),
            recipeID: recipe.id,
            recipeName: recipe.name,
            recipeNameLocalizationKey: recipe.nameLocalizationKey,
            method: recipe.method,
            doseGrams: recipeStore.activeDoseGrams,
            targetWaterGrams: totalTargetWaterGrams,
            actualWaterGrams: max(0, currentWeightGrams),
            targetRatio: recipeStore.activeRatio,
            totalTimeSeconds: elapsedSeconds,
            waterTemperatureCelsius: recipe.waterTemperatureCelsius,
            grindSize: recipe.grindSizeDescription,
            usedSimulatedScale: scaleService.transportMode == .simulated,
            samples: activeBrewSamples
        )
        latestSavedRecord = historyStore.recordBrew(from: draft)
    }

    /// Lets the user preview the target-reached vibration and chime from Settings.
    public func previewTargetReachedFeedback() {
        haptics.play(.stageTargetReached(stageIndex: 0), enabled: settings.hapticsEnabled)
        sound.play(.stageTargetReached(stageIndex: 0), enabled: settings.soundEffectsEnabled)
    }

    private func handleCues(_ cues: [BrewCue]) {
        for cue in cues {
            haptics.play(cue, enabled: settings.hapticsEnabled)
            sound.play(cue, enabled: settings.soundEffectsEnabled)
            switch cue {
            case .autoStarted:
                lastCueBannerText = "Pour detected — timer started!"
            case .approachingStageTarget(let index):
                if index < scaledStages.count {
                    let target = Int(scaledStages[index].cumulativeTargetGrams.rounded())
                    lastCueBannerText = "Approaching \(target) g — slow your pour"
                }
            case .stageTargetReached(let index):
                if index < scaledStages.count {
                    lastCueBannerText = "\(scaledStages[index].stage.name) target reached"
                }
            case .nextStageCountdown(let seconds):
                if let next = nextStage {
                    lastCueBannerText = "\(next.stage.name) in \(seconds)s"
                }
            case .stageStarted(let index):
                if index < scaledStages.count {
                    lastCueBannerText = "Begin \(scaledStages[index].stage.name)"
                }
            case .brewCompleted:
                lastCueBannerText = "Brew complete — enjoy your cup!"
            }
        }
    }

    private func updateScreenAwakeState() {
        #if canImport(UIKit)
        let shouldStayAwake = settings.keepScreenAwakeWhileBrewing
            && (engine.phase == .armed || engine.phase == .brewing)
        UIApplication.shared.isIdleTimerDisabled = shouldStayAwake
        #endif
    }
}
