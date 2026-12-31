import Foundation
import SwiftData

/// A timestamped telemetry point captured during a pour-over brew for plotting weight & flow curves.
public struct BrewSamplePoint: Codable, Equatable, Hashable, Sendable {
    public let elapsedSeconds: Double
    public let weightGrams: Double
    public let flowRateGramsPerSecond: Double

    public init(
        elapsedSeconds: Double,
        weightGrams: Double,
        flowRateGramsPerSecond: Double
    ) {
        self.elapsedSeconds = max(0, elapsedSeconds)
        self.weightGrams = max(0, weightGrams)
        self.flowRateGramsPerSecond = max(0, flowRateGramsPerSecond)
    }
}

/// Value snapshot of a completed brew session ready to be persisted into SwiftData.
public struct CompletedBrewDraft: Equatable, Sendable {
    public var brewedAt: Date
    public var recipeID: UUID?
    public var recipeName: String
    public var recipeNameLocalizationKey: String?
    public var method: BrewMethod
    public var doseGrams: Double
    public var targetWaterGrams: Double
    public var actualWaterGrams: Double
    public var targetRatio: Double
    public var totalTimeSeconds: TimeInterval
    public var waterTemperatureCelsius: Int
    public var grindSize: String
    public var usedSimulatedScale: Bool
    public var samples: [BrewSamplePoint]

    public init(
        brewedAt: Date = Date(),
        recipeID: UUID? = nil,
        recipeName: String,
        recipeNameLocalizationKey: String? = nil,
        method: BrewMethod,
        doseGrams: Double,
        targetWaterGrams: Double,
        actualWaterGrams: Double,
        targetRatio: Double,
        totalTimeSeconds: TimeInterval,
        waterTemperatureCelsius: Int = 94,
        grindSize: String = "",
        usedSimulatedScale: Bool = false,
        samples: [BrewSamplePoint] = []
    ) {
        self.brewedAt = brewedAt
        self.recipeID = recipeID
        self.recipeName = recipeName
        self.recipeNameLocalizationKey = recipeNameLocalizationKey
        self.method = method
        self.doseGrams = max(0, doseGrams)
        self.targetWaterGrams = max(0, targetWaterGrams)
        self.actualWaterGrams = max(0, actualWaterGrams)
        self.targetRatio = max(1, targetRatio)
        self.totalTimeSeconds = max(0, totalTimeSeconds)
        self.waterTemperatureCelsius = waterTemperatureCelsius
        self.grindSize = grindSize
        self.usedSimulatedScale = usedSimulatedScale
        self.samples = samples
    }
}

/// Persistent SwiftData model storing a single pour-over coffee brew log.
@Model
public final class BrewRecord {
    public var recordUUID: UUID = UUID()
    public var brewedAt: Date = Date()

    // Recipe & method snapshot
    public var recipeID: UUID?
    public var recipeName: String = ""
    public var recipeNameLocalizationKey: String?
    public var methodRawValue: String = BrewMethod.v60.rawValue

    // Measured brew parameters
    public var doseGrams: Double = 15.0
    public var targetWaterGrams: Double = 240.0
    public var actualWaterGrams: Double = 0.0
    public var targetRatio: Double = 16.0
    public var totalTimeSeconds: TimeInterval = 0.0
    public var waterTemperatureCelsius: Int = 94
    public var grindSize: String = ""

    // Barista tasting journal fields
    public var beanName: String = ""
    public var roaster: String = ""
    /// 0 means unrated; 1...5 represents star rating.
    public var rating: Int = 0
    public var tastingNotes: String = ""

    // Telemetry metadata
    public var usedSimulatedScale: Bool = false
    /// JSON-encoded `[BrewSamplePoint]` representing the weight & flow curve over time.
    public var samplesData: Data?

    public init(
        recordUUID: UUID = UUID(),
        brewedAt: Date = Date(),
        recipeID: UUID? = nil,
        recipeName: String,
        recipeNameLocalizationKey: String? = nil,
        method: BrewMethod,
        doseGrams: Double,
        targetWaterGrams: Double,
        actualWaterGrams: Double,
        targetRatio: Double,
        totalTimeSeconds: TimeInterval,
        waterTemperatureCelsius: Int = 94,
        grindSize: String = "",
        beanName: String = "",
        roaster: String = "",
        rating: Int = 0,
        tastingNotes: String = "",
        usedSimulatedScale: Bool = false,
        samples: [BrewSamplePoint] = []
    ) {
        self.recordUUID = recordUUID
        self.brewedAt = brewedAt
        self.recipeID = recipeID
        self.recipeName = recipeName
        self.recipeNameLocalizationKey = recipeNameLocalizationKey
        self.methodRawValue = method.rawValue
        self.doseGrams = max(0, doseGrams)
        self.targetWaterGrams = max(0, targetWaterGrams)
        self.actualWaterGrams = max(0, actualWaterGrams)
        self.targetRatio = max(1, targetRatio)
        self.totalTimeSeconds = max(0, totalTimeSeconds)
        self.waterTemperatureCelsius = waterTemperatureCelsius
        self.grindSize = grindSize
        self.beanName = beanName
        self.roaster = roaster
        self.rating = min(max(rating, 0), 5)
        self.tastingNotes = tastingNotes
        self.usedSimulatedScale = usedSimulatedScale
        self.samplesData = Self.encodeSamples(samples)
    }

    public convenience init(draft: CompletedBrewDraft) {
        self.init(
            brewedAt: draft.brewedAt,
            recipeID: draft.recipeID,
            recipeName: draft.recipeName,
            recipeNameLocalizationKey: draft.recipeNameLocalizationKey,
            method: draft.method,
            doseGrams: draft.doseGrams,
            targetWaterGrams: draft.targetWaterGrams,
            actualWaterGrams: draft.actualWaterGrams,
            targetRatio: draft.targetRatio,
            totalTimeSeconds: draft.totalTimeSeconds,
            waterTemperatureCelsius: draft.waterTemperatureCelsius,
            grindSize: draft.grindSize,
            usedSimulatedScale: draft.usedSimulatedScale,
            samples: draft.samples
        )
    }

    // MARK: - Derived Properties

    public var method: BrewMethod {
        get { BrewMethod(rawValue: methodRawValue) ?? .custom }
        set { methodRawValue = newValue.rawValue }
    }

    /// Actual achieved water-to-coffee ratio based on poured weight and dose.
    public var actualRatio: Double {
        guard doseGrams > 0, actualWaterGrams > 0 else { return targetRatio }
        return actualWaterGrams / doseGrams
    }

    /// Difference between actual poured water and target water in grams.
    public var waterDeltaGrams: Double {
        actualWaterGrams - targetWaterGrams
    }

    /// Decoded weight and flow-rate samples captured during the brew.
    public var samples: [BrewSamplePoint] {
        get { Self.decodeSamples(samplesData) }
        set { samplesData = Self.encodeSamples(newValue) }
    }

    /// Localized recipe display name (adapts automatically when language changes for built-in recipes).
    public func displayRecipeName(in locale: Locale) -> String {
        if let key = recipeNameLocalizationKey {
            return L10n.text(key, locale: locale)
        }
        return recipeName
    }

    /// Primary headline for list rows: prefers bean name if recorded, otherwise recipe name.
    public func primaryHeadline(in locale: Locale) -> String {
        let trimmedBean = beanName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedBean.isEmpty ? displayRecipeName(in: locale) : trimmedBean
    }

    private static func encodeSamples(_ samples: [BrewSamplePoint]) -> Data? {
        guard !samples.isEmpty else { return nil }
        return try? JSONEncoder().encode(samples)
    }

    private static func decodeSamples(_ data: Data?) -> [BrewSamplePoint] {
        guard let data,
              let decoded = try? JSONDecoder().decode([BrewSamplePoint].self, from: data) else {
            return []
        }
        return decoded
    }
}
