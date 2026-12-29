import Foundation

/// Curated pour-over recipes included with the app on first launch.
public enum BuiltInRecipes {
    public static let hoffmannV60ID = UUID(uuidString: "11111111-1111-4111-8111-111111111101")!
    public static let kasuya46ID = UUID(uuidString: "11111111-1111-4111-8111-111111111102")!
    public static let classicChemexID = UUID(uuidString: "11111111-1111-4111-8111-111111111103")!
    public static let kalitaWave185ID = UUID(uuidString: "11111111-1111-4111-8111-111111111104")!

    public static let all: [BrewRecipe] = [
        hoffmannV60,
        kasuya46,
        classicChemex,
        kalitaWave185,
    ]

    /// 1-cup V60 pulse pour recipe (15g : 250g, 1:16.7).
    public static let hoffmannV60 = BrewRecipe(
        id: hoffmannV60ID,
        name: "Better 1-Cup V60",
        author: "Pulse Pour Classic",
        method: .v60,
        defaultDoseGrams: 15,
        defaultRatio: 16.7,
        waterTemperatureCelsius: 96,
        grindSizeDescription: "Medium-Fine",
        notes: "Gentle circular pours with short pauses keep slurry temperature high and extraction even.",
        stages: [
            PourStage(
                name: "Bloom & Swirl",
                kind: .bloom,
                waterFraction: 0.20,
                durationSeconds: 45,
                note: "Wet all grounds evenly, give a gentle swirl, and let degas until 0:45."
            ),
            PourStage(
                name: "Second Pour",
                kind: .pour,
                waterFraction: 0.20,
                durationSeconds: 25,
                note: "Pour steadily in concentric circles to raise the water level."
            ),
            PourStage(
                name: "Third Pour",
                kind: .pour,
                waterFraction: 0.20,
                durationSeconds: 20,
                note: "Keep the stream gentle and close to the slurry."
            ),
            PourStage(
                name: "Fourth Pour",
                kind: .pour,
                waterFraction: 0.20,
                durationSeconds: 20,
                note: "Maintain steady flow around the center and outer edges."
            ),
            PourStage(
                name: "Final Pour",
                kind: .pour,
                waterFraction: 0.20,
                durationSeconds: 20,
                note: "Reach target brew weight, then give one gentle swirl to flatten the bed."
            ),
            PourStage(
                name: "Drawdown",
                kind: .drawdown,
                waterFraction: 0.0,
                durationSeconds: 50,
                note: "Allow the coffee bed to drain cleanly."
            ),
        ],
        isBuiltIn: true
    )

    /// 4:6 V60 recipe (20g : 300g, 1:15).
    public static let kasuya46 = BrewRecipe(
        id: kasuya46ID,
        name: "4:6 Method V60",
        author: "Balance & Strength",
        method: .v60,
        defaultDoseGrams: 20,
        defaultRatio: 15.0,
        waterTemperatureCelsius: 93,
        grindSizeDescription: "Medium-Coarse",
        notes: "First 40% tunes sweetness vs. acidity; final 60% tunes strength across three pours.",
        stages: [
            PourStage(
                name: "Bloom (Balance 1)",
                kind: .bloom,
                waterFraction: 0.167,
                durationSeconds: 45,
                note: "Pour slowly to saturate the coarse bed and wait for drawdown."
            ),
            PourStage(
                name: "Sweetness Pour (Balance 2)",
                kind: .pour,
                waterFraction: 0.233,
                durationSeconds: 45,
                note: "Completes the first 40% of water for rounder sweetness."
            ),
            PourStage(
                name: "Strength Pour 1",
                kind: .pour,
                waterFraction: 0.20,
                durationSeconds: 45,
                note: "Wait until slurry nears the bed before starting this pour."
            ),
            PourStage(
                name: "Strength Pour 2",
                kind: .pour,
                waterFraction: 0.20,
                durationSeconds: 45,
                note: "Steady spiral pour from center outward."
            ),
            PourStage(
                name: "Final Strength Pour",
                kind: .pour,
                waterFraction: 0.20,
                durationSeconds: 30,
                note: "Finish at target weight and let drain cleanly."
            ),
        ],
        isBuiltIn: true
    )

    /// Classic Chemex 2-cup recipe (30g : 500g, 1:16.7).
    public static let classicChemex = BrewRecipe(
        id: classicChemexID,
        name: "Classic Chemex",
        author: "Clean & Floral",
        method: .chemex,
        defaultDoseGrams: 30,
        defaultRatio: 16.7,
        waterTemperatureCelsius: 94,
        grindSizeDescription: "Medium-Coarse",
        notes: "Thick Chemex filters produce tea-like clarity; rinse the filter thoroughly before dosing.",
        stages: [
            PourStage(
                name: "Bloom",
                kind: .bloom,
                waterFraction: 0.14,
                durationSeconds: 45,
                note: "Saturate grounds thoroughly and let CO2 escape."
            ),
            PourStage(
                name: "First Main Pour",
                kind: .pour,
                waterFraction: 0.36,
                durationSeconds: 60,
                note: "Pour slowly in the center, spiraling outward while avoiding paper walls."
            ),
            PourStage(
                name: "Second Main Pour",
                kind: .pour,
                waterFraction: 0.30,
                durationSeconds: 55,
                note: "Keep water level roughly 2 cm below the rim."
            ),
            PourStage(
                name: "Final Top-Up",
                kind: .pour,
                waterFraction: 0.20,
                durationSeconds: 40,
                note: "Pour gently in the center to reach final target weight."
            ),
            PourStage(
                name: "Drawdown",
                kind: .drawdown,
                waterFraction: 0.0,
                durationSeconds: 60,
                note: "Remove filter once dripping slows to isolated drops."
            ),
        ],
        isBuiltIn: true
    )

    /// Kalita Wave 185 recipe (22g : 360g, 1:16.4).
    public static let kalitaWave185 = BrewRecipe(
        id: kalitaWave185ID,
        name: "Kalita Wave 185",
        author: "Flat-Bed Sweet",
        method: .kalitaWave,
        defaultDoseGrams: 22,
        defaultRatio: 16.4,
        waterTemperatureCelsius: 94,
        grindSizeDescription: "Medium",
        notes: "Flat-bottom brewer rewards centered pulse pours for balanced body and sweetness.",
        stages: [
            PourStage(
                name: "Bloom",
                kind: .bloom,
                waterFraction: 0.14,
                durationSeconds: 40,
                note: "Evenly saturate the flat coffee bed."
            ),
            PourStage(
                name: "Pulse 1",
                kind: .pour,
                waterFraction: 0.28,
                durationSeconds: 35,
                note: "Pour steadily in small circles near the center."
            ),
            PourStage(
                name: "Pulse 2",
                kind: .pour,
                waterFraction: 0.28,
                durationSeconds: 35,
                note: "Keep the water level consistent without overflowing the waves."
            ),
            PourStage(
                name: "Final Pulse",
                kind: .pour,
                waterFraction: 0.30,
                durationSeconds: 35,
                note: "Hit target weight with a slow, centered finish."
            ),
            PourStage(
                name: "Drawdown",
                kind: .drawdown,
                waterFraction: 0.0,
                durationSeconds: 50,
                note: "Let the flat bed drain evenly."
            ),
        ],
        isBuiltIn: true
    )
}
