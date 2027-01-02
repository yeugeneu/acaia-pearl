import Foundation
import Testing
@testable import AcaiaPearlBrew

@Suite("BrewSessionEngine")
struct BrewSessionEngineTests {
    @Test("Auto-starts after tare settles and pour exceeds threshold for 2 consecutive samples")
    func autoStartOnFirstPour() {
        let stages = BuiltInRecipes.hoffmannV60.scaledStages(doseGrams: 15, ratio: 16.0)
        var engine = BrewSessionEngine(
            scaledStages: stages,
            config: BrewEngineConfig(autoStartThresholdGrams: 1.5, autoStartConsecutiveSamples: 2)
        )

        engine.armForAutoStart(at: 10.0)
        #expect(engine.phase == .armed)
        #expect(!engine.isTareSettled)

        // Pre-tare residual weight should not trigger start.
        var cues = engine.processWeight(grams: 42.0, at: 10.1)
        #expect(engine.phase == .armed)
        #expect(cues.isEmpty)

        // Tare settles near 0 g.
        cues = engine.processWeight(grams: 0.1, at: 10.3)
        #expect(engine.isTareSettled)
        #expect(engine.phase == .armed)
        #expect(cues.isEmpty)

        // Single brief bump should not trigger start.
        cues = engine.processWeight(grams: 2.0, at: 10.4)
        #expect(engine.phase == .armed)
        cues = engine.processWeight(grams: 0.2, at: 10.5)
        #expect(engine.phase == .armed)

        // Two consecutive pour samples above threshold trigger auto-start.
        _ = engine.processWeight(grams: 2.2, at: 10.6)
        #expect(engine.phase == .armed)
        cues = engine.processWeight(grams: 3.4, at: 10.7)
        #expect(engine.phase == .brewing)
        #expect(cues.contains(.autoStarted))
        #expect(cues.contains(.stageStarted(stageIndex: 0)))
    }

    @Test("Emits approaching, target reached, countdown, stage transitions, and completion cues")
    func guidedStageCuesAndCompletion() {
        let stages = BuiltInRecipes.hoffmannV60.scaledStages(doseGrams: 15, ratio: 16.0)
        // Total water = 240 g; Bloom (20%) = 48 g, duration 45s.
        var engine = BrewSessionEngine(scaledStages: stages)
        let startCues = engine.startImmediately()
        #expect(startCues == [.stageStarted(stageIndex: 0)])

        // Approaching 48 g (within 5 g).
        let approachCues = engine.processWeight(grams: 44.0, at: 5.0)
        #expect(approachCues == [.approachingStageTarget(stageIndex: 0)])

        // Repeating near target does not duplicate cue.
        #expect(engine.processWeight(grams: 45.0, at: 5.1).isEmpty)

        // Reaching bloom target.
        let reachedCues = engine.processWeight(grams: 48.0, at: 6.0)
        #expect(reachedCues == [.stageTargetReached(stageIndex: 0)])

        // Countdown 3 seconds before second pour (t = 42s).
        let countdownCues = engine.advanceTime(by: 42.1)
        #expect(countdownCues == [.nextStageCountdown(secondsRemaining: 3)])

        // Crossing into stage 2 (t = 45.1s).
        let transitionCues = engine.advanceTime(by: 3.0)
        #expect(transitionCues.contains(.stageStarted(stageIndex: 1)))
        #expect(engine.activeStage?.index == 1)

        // Advancing past total duration completes brew.
        let completeCues = engine.advanceTime(by: 200.0)
        #expect(completeCues == [.brewCompleted])
        #expect(engine.phase == .completed)
    }
}
