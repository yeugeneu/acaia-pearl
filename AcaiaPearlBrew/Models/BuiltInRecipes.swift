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
                note: "Wet all grounds evenly, give a gentle swirl, and let degas until 0:45.",
                nameLocalizationKey: "recipe.hoffmann.s1.name",
                noteLocalizationKey: "recipe.hoffmann.s1.note"
            ),
            PourStage(
                name: "Second Pour",
                kind: .pour,
                waterFraction: 0.20,
                durationSeconds: 25,
                note: "Pour steadily in concentric circles to raise the water level.",
                nameLocalizationKey: "recipe.hoffmann.s2.name",
                noteLocalizationKey: "recipe.hoffmann.s2.note"
            ),
            PourStage(
                name: "Third Pour",
                kind: .pour,
                waterFraction: 0.20,
                durationSeconds: 20,
                note: "Keep the stream gentle and close to the slurry.",
                nameLocalizationKey: "recipe.hoffmann.s3.name",
                noteLocalizationKey: "recipe.hoffmann.s3.note"
            ),
            PourStage(
                name: "Fourth Pour",
                kind: .pour,
                waterFraction: 0.20,
                durationSeconds: 20,
                note: "Maintain steady flow around the center and outer edges.",
                nameLocalizationKey: "recipe.hoffmann.s4.name",
                noteLocalizationKey: "recipe.hoffmann.s4.note"
            ),
            PourStage(
                name: "Final Pour",
                kind: .pour,
                waterFraction: 0.20,
                durationSeconds: 20,
                note: "Reach target brew weight, then give one gentle swirl to flatten the bed.",
                nameLocalizationKey: "recipe.hoffmann.s5.name",
                noteLocalizationKey: "recipe.hoffmann.s5.note"
            ),
            PourStage(
                name: "Drawdown",
                kind: .drawdown,
                waterFraction: 0.0,
                durationSeconds: 50,
                note: "Allow the coffee bed to drain cleanly.",
                nameLocalizationKey: "recipe.hoffmann.s6.name",
                noteLocalizationKey: "recipe.hoffmann.s6.note"
            ),
        ],
        isBuiltIn: true,
        nameLocalizationKey: "recipe.hoffmann.name",
        notesLocalizationKey: "recipe.hoffmann.notes"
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
                note: "Pour slowly to saturate the coarse bed and wait for drawdown.",
                nameLocalizationKey: "recipe.kasuya.s1.name",
                noteLocalizationKey: "recipe.kasuya.s1.note"
            ),
            PourStage(
                name: "Sweetness Pour (Balance 2)",
                kind: .pour,
                waterFraction: 0.233,
                durationSeconds: 45,
                note: "Completes the first 40% of water for rounder sweetness.",
                nameLocalizationKey: "recipe.kasuya.s2.name",
                noteLocalizationKey: "recipe.kasuya.s2.note"
            ),
            PourStage(
                name: "Strength Pour 1",
                kind: .pour,
                waterFraction: 0.20,
                durationSeconds: 45,
                note: "Wait until slurry nears the bed before starting this pour.",
                nameLocalizationKey: "recipe.kasuya.s3.name",
                noteLocalizationKey: "recipe.kasuya.s3.note"
            ),
            PourStage(
                name: "Strength Pour 2",
                kind: .pour,
                waterFraction: 0.20,
                durationSeconds: 45,
                note: "Steady spiral pour from center outward.",
                nameLocalizationKey: "recipe.kasuya.s4.name",
                noteLocalizationKey: "recipe.kasuya.s4.note"
            ),
            PourStage(
                name: "Final Strength Pour",
                kind: .pour,
                waterFraction: 0.20,
                durationSeconds: 30,
                note: "Finish at target weight and let drain cleanly.",
                nameLocalizationKey: "recipe.kasuya.s5.name",
                noteLocalizationKey: "recipe.kasuya.s5.note"
            ),
        ],
        isBuiltIn: true,
        nameLocalizationKey: "recipe.kasuya.name",
        notesLocalizationKey: "recipe.kasuya.notes"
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
                note: "Saturate grounds thoroughly and let CO2 escape.",
                nameLocalizationKey: "recipe.chemex.s1.name",
                noteLocalizationKey: "recipe.chemex.s1.note"
            ),
            PourStage(
                name: "First Main Pour",
                kind: .pour,
                waterFraction: 0.36,
                durationSeconds: 60,
                note: "Pour slowly in the center, spiraling outward while avoiding paper walls.",
                nameLocalizationKey: "recipe.chemex.s2.name",
                noteLocalizationKey: "recipe.chemex.s2.note"
            ),
            PourStage(
                name: "Second Main Pour",
                kind: .pour,
                waterFraction: 0.30,
                durationSeconds: 55,
                note: "Keep water level roughly 2 cm below the rim.",
                nameLocalizationKey: "recipe.chemex.s3.name",
                noteLocalizationKey: "recipe.chemex.s3.note"
            ),
            PourStage(
                name: "Final Top-Up",
                kind: .pour,
                waterFraction: 0.20,
                durationSeconds: 40,
                note: "Pour gently in the center to reach final target weight.",
                nameLocalizationKey: "recipe.chemex.s4.name",
                noteLocalizationKey: "recipe.chemex.s4.note"
            ),
            PourStage(
                name: "Drawdown",
                kind: .drawdown,
                waterFraction: 0.0,
                durationSeconds: 60,
                note: "Remove filter once dripping slows to isolated drops.",
                nameLocalizationKey: "recipe.chemex.s5.name",
                noteLocalizationKey: "recipe.chemex.s5.note"
            ),
        ],
        isBuiltIn: true,
        nameLocalizationKey: "recipe.chemex.name",
        notesLocalizationKey: "recipe.chemex.notes"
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
                note: "Evenly saturate the flat coffee bed.",
                nameLocalizationKey: "recipe.kalita.s1.name",
                noteLocalizationKey: "recipe.kalita.s1.note"
            ),
            PourStage(
                name: "Pulse 1",
                kind: .pour,
                waterFraction: 0.28,
                durationSeconds: 35,
                note: "Pour steadily in small circles near the center.",
                nameLocalizationKey: "recipe.kalita.s2.name",
                noteLocalizationKey: "recipe.kalita.s2.note"
            ),
            PourStage(
                name: "Pulse 2",
                kind: .pour,
                waterFraction: 0.28,
                durationSeconds: 35,
                note: "Keep the water level consistent without overflowing the waves.",
                nameLocalizationKey: "recipe.kalita.s3.name",
                noteLocalizationKey: "recipe.kalita.s3.note"
            ),
            PourStage(
                name: "Final Pulse",
                kind: .pour,
                waterFraction: 0.30,
                durationSeconds: 35,
                note: "Hit target weight with a slow, centered finish.",
                nameLocalizationKey: "recipe.kalita.s4.name",
                noteLocalizationKey: "recipe.kalita.s4.note"
            ),
            PourStage(
                name: "Drawdown",
                kind: .drawdown,
                waterFraction: 0.0,
                durationSeconds: 50,
                note: "Let the flat bed drain evenly.",
                nameLocalizationKey: "recipe.kalita.s5.name",
                noteLocalizationKey: "recipe.kalita.s5.note"
            ),
        ],
        isBuiltIn: true,
        nameLocalizationKey: "recipe.kalita.name",
        notesLocalizationKey: "recipe.kalita.notes"
    )
}
