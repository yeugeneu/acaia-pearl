import Foundation
import SwiftData
import Testing
@testable import AcaiaPearlBrew

@Suite("BrewHistoryStore (SwiftData)")
@MainActor
struct BrewHistoryStoreTests {
    @Test("Persists, sorts newest-first, updates, and deletes BrewRecord in SwiftData")
    func crudLifecycle() throws {
        let container = try BrewHistoryStore.makeContainer(inMemory: true)
        let store = BrewHistoryStore(modelContext: container.mainContext)

        let earlier = Date(timeIntervalSince1970: 1_700_000_000)
        let later = Date(timeIntervalSince1970: 1_700_003_600)

        let samples = [
            BrewSamplePoint(elapsedSeconds: 0, weightGrams: 0, flowRateGramsPerSecond: 0),
            BrewSamplePoint(elapsedSeconds: 45, weightGrams: 48, flowRateGramsPerSecond: 3.8),
            BrewSamplePoint(elapsedSeconds: 180, weightGrams: 241.5, flowRateGramsPerSecond: 0.2),
        ]

        let firstDraft = CompletedBrewDraft(
            brewedAt: earlier,
            recipeID: BuiltInRecipes.hoffmannV60.id,
            recipeName: BuiltInRecipes.hoffmannV60.name,
            recipeNameLocalizationKey: BuiltInRecipes.hoffmannV60.nameLocalizationKey,
            method: .v60,
            doseGrams: 15.0,
            targetWaterGrams: 240.0,
            actualWaterGrams: 241.5,
            targetRatio: 16.0,
            totalTimeSeconds: 180,
            waterTemperatureCelsius: 94,
            grindSize: "Medium-Fine",
            usedSimulatedScale: false,
            samples: samples
        )

        let secondDraft = CompletedBrewDraft(
            brewedAt: later,
            recipeID: BuiltInRecipes.kalitaWave185.id,
            recipeName: BuiltInRecipes.kalitaWave185.name,
            recipeNameLocalizationKey: BuiltInRecipes.kalitaWave185.nameLocalizationKey,
            method: .kalitaWave,
            doseGrams: 20.0,
            targetWaterGrams: 320.0,
            actualWaterGrams: 318.0,
            targetRatio: 16.0,
            totalTimeSeconds: 195,
            waterTemperatureCelsius: 93,
            grindSize: "Medium",
            usedSimulatedScale: true,
            samples: []
        )

        let savedFirst = store.recordBrew(from: firstDraft)
        let savedSecond = store.recordBrew(from: secondDraft)

        let fetched = store.fetchAll()
        #expect(fetched.count == 2)
        #expect(fetched[0].recordUUID == savedSecond.recordUUID)
        #expect(fetched[1].recordUUID == savedFirst.recordUUID)

        // Verify derived metrics & sample curve round-trip.
        #expect(abs(savedFirst.actualRatio - 16.1) < 0.001)
        #expect(abs(savedFirst.waterDeltaGrams - 1.5) < 0.001)
        #expect(savedFirst.samples == samples)
        #expect(savedFirst.method == .v60)

        // Update journal metadata and persist.
        savedFirst.beanName = "Ethiopia Guji Washed"
        savedFirst.roaster = "Simple Kaffa"
        savedFirst.rating = 5
        savedFirst.tastingNotes = "Jasmine, white peach, crisp finish"
        store.saveChanges()

        let reloaded = store.fetchAll()
        let updatedFirst = try #require(reloaded.first { $0.recordUUID == savedFirst.recordUUID })
        #expect(updatedFirst.beanName == "Ethiopia Guji Washed")
        #expect(updatedFirst.rating == 5)
        #expect(updatedFirst.primaryHeadline(in: Locale(identifier: "en")) == "Ethiopia Guji Washed")

        // Delete one record and verify persistence.
        store.delete(savedSecond)
        let afterDelete = store.fetchAll()
        #expect(afterDelete.count == 1)
        #expect(afterDelete[0].recordUUID == savedFirst.recordUUID)
    }

    @Test("BrewCoordinator automatically records a completed brew once into SwiftData")
    func coordinatorAutoRecordsOnCompletion() async throws {
        let container = try BrewHistoryStore.makeContainer(inMemory: true)
        let store = BrewHistoryStore(modelContext: container.mainContext)

        let suiteName = "BrewHistoryStoreTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let recipeStore = RecipeStore(defaults: defaults)
        let settings = AppSettings(defaults: defaults)
        settings.hapticsEnabled = false
        settings.soundEffectsEnabled = false

        let coordinator = BrewCoordinator(
            scaleService: ScaleService(),
            recipeStore: recipeStore,
            settings: settings,
            historyStore: store
        )

        await coordinator.startBrewImmediately()
        await coordinator.finishBrewNow()
        // Calling finishBrewNow a second time should not create a duplicate log.
        await coordinator.finishBrewNow()

        let records = store.fetchAll()
        #expect(records.count == 1)
        #expect(coordinator.latestSavedRecord?.recordUUID == records[0].recordUUID)
        #expect(records[0].recipeID == recipeStore.selectedRecipe.id)
        #expect(records[0].doseGrams == recipeStore.activeDoseGrams)

        // Reset clears latestSavedRecord reference without deleting persisted history.
        await coordinator.resetBrew()
        #expect(coordinator.latestSavedRecord == nil)
        #expect(store.fetchAll().count == 1)
    }
}
