import Foundation

/// Presets for common specialty pour-over brew ratios.
public struct RatioPreset: Identifiable, Equatable, Sendable {
    public let id: String
    public let label: String
    public let ratio: Double
    public let description: String

    public static let all: [RatioPreset] = [
        RatioPreset(id: "strong", label: "1:15", ratio: 15.0, description: "Rich & bold"),
        RatioPreset(id: "balanced", label: "1:16", ratio: 16.0, description: "Sweet & balanced"),
        RatioPreset(id: "classic", label: "1:16.7", ratio: 16.7, description: "Golden cup"),
        RatioPreset(id: "light", label: "1:17.5", ratio: 17.5, description: "Tea-like & bright"),
    ]

    public func localizedDescription(in locale: Locale) -> String {
        L10n.text("preset.\(id)", locale: locale)
    }
}

/// Bidirectional coffee-to-water ratio calculator that auto-scales recipe pour stages.
public enum RatioCalculator {
    public static let minDoseGrams: Double = 6.0
    public static let maxDoseGrams: Double = 80.0
    public static let minRatio: Double = 10.0
    public static let maxRatio: Double = 22.0
    public static let minWaterGrams: Double = 80.0
    public static let maxWaterGrams: Double = 1500.0

    /// Computes total brew water (g) from coffee dose (g) and ratio (1:X), rounded to the nearest gram.
    public static func waterGrams(forDose doseGrams: Double, ratio: Double) -> Double {
        let clampedDose = clamp(doseGrams, min: minDoseGrams, max: maxDoseGrams)
        let clampedRatio = clamp(ratio, min: minRatio, max: maxRatio)
        return (clampedDose * clampedRatio).rounded()
    }

    /// Computes coffee dose (g) from desired total water (g) and ratio (1:X), rounded to 0.5 g.
    public static func doseGrams(forWater waterGrams: Double, ratio: Double) -> Double {
        let clampedWater = clamp(waterGrams, min: minWaterGrams, max: maxWaterGrams)
        let clampedRatio = clamp(ratio, min: minRatio, max: maxRatio)
        let rawDose = clampedWater / clampedRatio
        return ((rawDose * 2.0).rounded() / 2.0)
    }

    /// Computes brew ratio (1:X) from dose and water weight, rounded to 0.1.
    public static func ratio(forDose doseGrams: Double, waterGrams: Double) -> Double {
        guard doseGrams > 0 else { return 16.0 }
        let raw = waterGrams / doseGrams
        return ((clamp(raw, min: minRatio, max: maxRatio) * 10.0).rounded() / 10.0)
    }

    /// Scales every pour stage of a recipe so cumulative water targets match `waterGrams(forDose:ratio:)` exactly.
    public static func scaledStages(
        for recipe: BrewRecipe,
        doseGrams: Double,
        ratio: Double
    ) -> [ScaledPourStage] {
        let totalWater = waterGrams(forDose: doseGrams, ratio: ratio)
        let totalFraction = recipe.stages
            .filter { $0.kind.addsWater }
            .reduce(0.0) { $0 + $1.waterFraction }

        var elapsed: TimeInterval = 0
        var cumulativeFraction: Double = 0
        var previousCumulativeGrams: Double = 0
        var result: [ScaledPourStage] = []

        // Identify the last water-adding stage so rounding guarantees exact totalWater.
        let lastWaterStageIndex = recipe.stages.lastIndex(where: { $0.kind.addsWater && $0.waterFraction > 0 })

        for (index, stage) in recipe.stages.enumerated() {
            let start = elapsed
            let end = start + stage.durationSeconds
            elapsed = end

            let cumulativeGrams: Double
            let stageGrams: Double

            if stage.kind.addsWater && totalFraction > 0 && stage.waterFraction > 0 {
                let normalizedFraction = stage.waterFraction / totalFraction
                cumulativeFraction += normalizedFraction

                if index == lastWaterStageIndex {
                    cumulativeGrams = totalWater
                } else {
                    cumulativeGrams = min(totalWater, (totalWater * cumulativeFraction).rounded())
                }
                stageGrams = max(0, cumulativeGrams - previousCumulativeGrams)
                previousCumulativeGrams = cumulativeGrams
            } else {
                cumulativeGrams = previousCumulativeGrams
                stageGrams = 0
            }

            result.append(
                ScaledPourStage(
                    id: stage.id,
                    index: index,
                    stage: stage,
                    stageWaterGrams: stageGrams,
                    cumulativeTargetGrams: cumulativeGrams,
                    startTimeSeconds: start,
                    endTimeSeconds: end
                )
            )
        }

        return result
    }

    private static func clamp(_ value: Double, min lower: Double, max upper: Double) -> Double {
        Swift.min(Swift.max(value, lower), upper)
    }
}
