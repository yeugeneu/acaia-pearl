import Foundation
import Observation

/// Persists built-in and user-created pour-over recipes plus active dose/ratio preferences.
@MainActor
@Observable
public final class RecipeStore {
    private static let customRecipesKey = "acaia_pearl_custom_recipes_v1"
    private static let selectedRecipeIDKey = "acaia_pearl_selected_recipe_id_v1"
    private static let doseKey = "acaia_pearl_active_dose_v1"
    private static let ratioKey = "acaia_pearl_active_ratio_v1"

    public private(set) var recipes: [BrewRecipe]
    public var selectedRecipeID: UUID {
        didSet {
            defaults.set(selectedRecipeID.uuidString, forKey: Self.selectedRecipeIDKey)
        }
    }

    public var activeDoseGrams: Double {
        didSet {
            defaults.set(activeDoseGrams, forKey: Self.doseKey)
        }
    }

    public var activeRatio: Double {
        didSet {
            defaults.set(activeRatio, forKey: Self.ratioKey)
        }
    }

    @ObservationIgnored private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let savedCustom: [BrewRecipe]
        if let data = defaults.data(forKey: Self.customRecipesKey),
           let decoded = try? JSONDecoder().decode([BrewRecipe].self, from: data) {
            savedCustom = decoded
        } else {
            savedCustom = []
        }

        let merged = BuiltInRecipes.all + savedCustom
        self.recipes = merged

        let selectedID: UUID
        if let savedIDString = defaults.string(forKey: Self.selectedRecipeIDKey),
           let savedID = UUID(uuidString: savedIDString),
           merged.contains(where: { $0.id == savedID }) {
            selectedID = savedID
        } else {
            selectedID = BuiltInRecipes.hoffmannV60.id
        }
        self.selectedRecipeID = selectedID

        let initialRecipe = merged.first(where: { $0.id == selectedID }) ?? BuiltInRecipes.hoffmannV60
        let storedDose = defaults.double(forKey: Self.doseKey)
        let storedRatio = defaults.double(forKey: Self.ratioKey)

        self.activeDoseGrams = storedDose > 0 ? storedDose : initialRecipe.defaultDoseGrams
        self.activeRatio = storedRatio > 0 ? storedRatio : initialRecipe.defaultRatio
    }

    public var selectedRecipe: BrewRecipe {
        recipes.first(where: { $0.id == selectedRecipeID }) ?? BuiltInRecipes.hoffmannV60
    }

    public var activeTargetWaterGrams: Double {
        RatioCalculator.waterGrams(forDose: activeDoseGrams, ratio: activeRatio)
    }

    public var activeScaledStages: [ScaledPourStage] {
        selectedRecipe.scaledStages(doseGrams: activeDoseGrams, ratio: activeRatio)
    }

    /// Selects a recipe and optionally applies its default dose and ratio.
    public func select(_ recipe: BrewRecipe, applyDefaults: Bool = true) {
        selectedRecipeID = recipe.id
        if applyDefaults {
            activeDoseGrams = recipe.defaultDoseGrams
            activeRatio = recipe.defaultRatio
        }
    }

    /// Applies custom dose and ratio values (for example from the Ratio Calculator tab).
    public func applyBrewParameters(recipeID: UUID? = nil, doseGrams: Double, ratio: Double) {
        if let recipeID, recipes.contains(where: { $0.id == recipeID }) {
            selectedRecipeID = recipeID
        }
        activeDoseGrams = doseGrams
        activeRatio = ratio
    }

    /// Adds a new custom recipe or updates an existing custom recipe.
    public func saveCustomRecipe(_ recipe: BrewRecipe) {
        var custom = recipe
        custom.isBuiltIn = false

        if let index = recipes.firstIndex(where: { $0.id == custom.id && !$0.isBuiltIn }) {
            recipes[index] = custom
        } else {
            recipes.append(custom)
        }
        persistCustomRecipes()
    }

    /// Duplicates any recipe (built-in or custom) into an editable custom copy.
    @discardableResult
    public func duplicateRecipe(_ recipe: BrewRecipe, locale: Locale = .autoupdatingCurrent) -> BrewRecipe {
        let copy = BrewRecipe(
            id: UUID(),
            name: "\(recipe.displayName(in: locale)) Copy",
            author: recipe.author.isEmpty ? "Custom" : recipe.author,
            method: recipe.method,
            defaultDoseGrams: recipe.defaultDoseGrams,
            defaultRatio: recipe.defaultRatio,
            waterTemperatureCelsius: recipe.waterTemperatureCelsius,
            grindSizeDescription: recipe.grindSizeDescription,
            notes: recipe.displayNotes(in: locale),
            stages: recipe.stages.map {
                PourStage(
                    id: UUID(),
                    name: $0.displayName(in: locale),
                    kind: $0.kind,
                    waterFraction: $0.waterFraction,
                    durationSeconds: $0.durationSeconds,
                    note: $0.displayNote(in: locale)
                )
            },
            isBuiltIn: false
        )
        recipes.append(copy)
        persistCustomRecipes()
        return copy
    }

    /// Deletes a custom recipe (built-in recipes are protected).
    public func deleteRecipe(id: UUID) {
        guard let target = recipes.first(where: { $0.id == id }), !target.isBuiltIn else { return }
        recipes.removeAll { $0.id == id }
        if selectedRecipeID == id {
            select(BuiltInRecipes.hoffmannV60, applyDefaults: true)
        }
        persistCustomRecipes()
    }

    private func persistCustomRecipes() {
        let customOnly = recipes.filter { !$0.isBuiltIn }
        if let data = try? JSONEncoder().encode(customOnly) {
            defaults.set(data, forKey: Self.customRecipesKey)
        }
    }
}
