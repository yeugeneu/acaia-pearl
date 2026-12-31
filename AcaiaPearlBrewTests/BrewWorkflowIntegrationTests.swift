import Foundation
import SwiftData
import Testing
@testable import AcaiaPearlBrew

@Suite("Brew Workflow Integration Tests")
@MainActor
struct BrewWorkflowIntegrationTests {
    @Test("End-to-end: simulated Acaia scale connection, brew lifecycle, pause/resume, and SwiftData log")
    func simulatedScaleFullBrewLifecycle() async throws {
        let container = try BrewHistoryStore.makeContainer(inMemory: true)
        let historyStore = BrewHistoryStore(modelContext: container.mainContext)

        let suiteName = "BrewWorkflowIntegrationTests.sim.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let scaleService = ScaleService(mode: .simulated)
        let recipeStore = RecipeStore(defaults: defaults)
        let settings = AppSettings(defaults: defaults)
        settings.hapticsEnabled = false
        settings.soundEffectsEnabled = false
        settings.autoStartEnabled = false

        let coordinator = BrewCoordinator(
            scaleService: scaleService,
            recipeStore: recipeStore,
            settings: settings,
            historyStore: historyStore
        )

        // 1. Connect to AcaiaSDK's built-in simulated scale
        await scaleService.connectSimulatedScale()
        defer {
            Task { await scaleService.disconnect() }
        }
        #expect(scaleService.isConnected)
        #expect(scaleService.transportMode == .simulated)
        #expect(scaleService.connectedScaleName != nil)

        // 2. Start brew, let clock tick, pause, resume, then finish
        await coordinator.startBrewImmediately()
        #expect(coordinator.phase == .brewing)

        try await Task.sleep(for: .milliseconds(300))
        await coordinator.pauseBrew()
        #expect(coordinator.phase == .paused)
        let pausedElapsed = coordinator.elapsedSeconds
        #expect(pausedElapsed > 0)

        try await Task.sleep(for: .milliseconds(250))
        #expect(abs(coordinator.elapsedSeconds - pausedElapsed) < 0.05)

        await coordinator.resumeBrew()
        #expect(coordinator.phase == .brewing)
        try await Task.sleep(for: .milliseconds(250))

        await coordinator.finishBrewNow()
        #expect(coordinator.phase == .completed)

        // 3. Verify automatic SwiftData persistence with curve samples & simulated flag
        let records = historyStore.fetchAll()
        #expect(records.count == 1)
        let saved = try #require(records.first)
        #expect(saved.usedSimulatedScale == true)
        #expect(saved.totalTimeSeconds >= pausedElapsed)
        #expect(saved.recipeID == recipeStore.selectedRecipe.id)
        #expect(saved.doseGrams == recipeStore.activeDoseGrams)
        #expect(saved.targetWaterGrams == coordinator.totalTargetWaterGrams)
        #expect(!saved.samples.isEmpty)

        await scaleService.disconnect()
        #expect(!scaleService.isConnected)
    }

    @Test("End-to-end: custom recipe persistence, ratio scaling, SwiftData journal edit, and Brew Again")
    func customRecipeToHistoryAndBrewAgain() async throws {
        let container = try BrewHistoryStore.makeContainer(inMemory: true)
        let historyStore = BrewHistoryStore(modelContext: container.mainContext)

        let suiteName = "BrewWorkflowIntegrationTests.custom.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        // 1. Create and persist a custom Origami recipe
        let initialStore = RecipeStore(defaults: defaults)
        let customRecipe = BrewRecipe(
            name: "Morning Origami",
            author: "Tester",
            method: .origami,
            defaultDoseGrams: 18.0,
            defaultRatio: 15.0,
            waterTemperatureCelsius: 92,
            grindSizeDescription: "C40 24 clicks",
            notes: "Bright washed Ethiopian",
            stages: [
                PourStage(name: "Bloom", kind: .bloom, waterFraction: 0.2, durationSeconds: 40),
                PourStage(name: "Main Pour", kind: .pour, waterFraction: 0.8, durationSeconds: 80),
                PourStage(name: "Drawdown", kind: .drawdown, waterFraction: 0.0, durationSeconds: 40),
            ],
            isBuiltIn: false
        )
        initialStore.saveCustomRecipe(customRecipe)
        initialStore.applyBrewParameters(recipeID: customRecipe.id, doseGrams: 20.0, ratio: 16.5)

        // 2. Reload RecipeStore from UserDefaults to verify persistence across launches
        let reloadedStore = RecipeStore(defaults: defaults)
        #expect(reloadedStore.selectedRecipe.id == customRecipe.id)
        #expect(reloadedStore.activeDoseGrams == 20.0)
        #expect(reloadedStore.activeRatio == 16.5)
        #expect(abs(reloadedStore.activeTargetWaterGrams - 330.0) < 0.1)

        // 3. Run a brew session using the reloaded recipe & simulate pour progression
        let scaleService = ScaleService(mode: .simulated)
        let settings = AppSettings(defaults: defaults)
        settings.hapticsEnabled = false
        settings.soundEffectsEnabled = false
        settings.autoStartEnabled = false

        let coordinator = BrewCoordinator(
            scaleService: scaleService,
            recipeStore: reloadedStore,
            settings: settings,
            historyStore: historyStore
        )

        await coordinator.startBrewImmediately()
        let baseTime = Date.timeIntervalSinceReferenceDate
        scaleService.onWeightReading?(66.0, baseTime + 1.0)
        scaleService.onWeightReading?(200.0, baseTime + 2.0)
        scaleService.onWeightReading?(331.5, baseTime + 3.0)
        try await Task.sleep(for: .milliseconds(250))
        await coordinator.finishBrewNow()

        // 4. Verify SwiftData record and edit tasting notes
        let saved = try #require(coordinator.latestSavedRecord)
        #expect(saved.recipeID == customRecipe.id)
        #expect(saved.recipeName == "Morning Origami")
        #expect(saved.method == .origami)
        #expect(saved.doseGrams == 20.0)
        #expect(abs(saved.targetWaterGrams - 330.0) < 0.1)
        #expect(abs(saved.actualWaterGrams - 331.5) < 0.1)
        #expect(abs(saved.waterDeltaGrams - 1.5) < 0.1)
        #expect(saved.waterTemperatureCelsius == 92)
        #expect(saved.grindSize == "C40 24 clicks")

        saved.beanName = "Kenya AA Nyeri"
        saved.roaster = "Fika Fika"
        saved.rating = 5
        saved.tastingNotes = "Blackcurrant, juicy grapefruit, syrupy body"
        historyStore.saveChanges()

        // 5. Switch to a different recipe, then trigger "Brew Again" from the saved record
        await coordinator.resetBrew()
        reloadedStore.select(BuiltInRecipes.classicChemex, applyDefaults: true)
        coordinator.syncRecipeAndSettings()
        #expect(reloadedStore.selectedRecipe.id == BuiltInRecipes.classicChemex.id)

        coordinator.loadParameters(from: saved)
        #expect(reloadedStore.selectedRecipe.id == customRecipe.id)
        #expect(reloadedStore.activeDoseGrams == 20.0)
        #expect(reloadedStore.activeRatio == 16.5)
        #expect(abs(coordinator.totalTargetWaterGrams - 330.0) < 0.1)
    }

    @Test("End-to-end: armed auto-start pour detection transitions to brewing and logs completion")
    func armedAutoStartToSwiftDataLog() async throws {
        let container = try BrewHistoryStore.makeContainer(inMemory: true)
        let historyStore = BrewHistoryStore(modelContext: container.mainContext)

        let suiteName = "BrewWorkflowIntegrationTests.autostart.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let scaleService = ScaleService(mode: .simulated)
        let recipeStore = RecipeStore(defaults: defaults)
        let settings = AppSettings(defaults: defaults)
        settings.hapticsEnabled = false
        settings.soundEffectsEnabled = false
        settings.autoStartEnabled = true
        settings.autoStartThresholdGrams = 1.5

        let coordinator = BrewCoordinator(
            scaleService: scaleService,
            recipeStore: recipeStore,
            settings: settings,
            historyStore: historyStore
        )

        await scaleService.connectSimulatedScale()
        defer {
            Task { await scaleService.disconnect() }
        }

        await coordinator.startGuidedBrew()
        #expect(coordinator.phase == .armed)

        // Feed settled tare reading followed by consecutive pour samples above threshold
        let now = Date.timeIntervalSinceReferenceDate
        scaleService.onWeightReading?(0.0, now + 0.1)
        scaleService.onWeightReading?(2.4, now + 0.2)
        scaleService.onWeightReading?(4.8, now + 0.3)

        #expect(coordinator.phase == .brewing)

        try await Task.sleep(for: .milliseconds(250))
        await coordinator.finishBrewNow()

        #expect(coordinator.phase == .completed)
        let records = historyStore.fetchAll()
        #expect(records.count == 1)
        #expect(records[0].totalTimeSeconds > 0)

        await scaleService.disconnect()
    }
}
