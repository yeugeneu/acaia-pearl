import SwiftUI

enum AppTab: Hashable {
    case brew
    case recipes
    case calculator
}

struct ContentView: View {
    @Bindable var coordinator: BrewCoordinator
    @State private var selectedTab: AppTab = .brew
    @State private var showingScaleSheet = false
    @State private var showingSettingsSheet = false

    var body: some View {
        TabView(selection: $selectedTab) {
            BrewView(
                coordinator: coordinator,
                showingScaleSheet: $showingScaleSheet,
                showingSettingsSheet: $showingSettingsSheet,
                onOpenCalculator: { selectedTab = .calculator }
            )
            .tabItem {
                Label("Brew", systemImage: "cup.and.saucer.fill")
            }
            .tag(AppTab.brew)

            RecipesView(
                recipeStore: coordinator.recipeStore,
                onSelectForBrew: { recipe in
                    coordinator.recipeStore.select(recipe, applyDefaults: true)
                    coordinator.syncRecipeAndSettings()
                    selectedTab = .brew
                }
            )
            .tabItem {
                Label("Recipes", systemImage: "list.bullet.rectangle.portrait")
            }
            .tag(AppTab.recipes)

            RatioCalculatorView(
                recipeStore: coordinator.recipeStore,
                onApplyAndBrew: { recipeID, dose, ratio in
                    coordinator.recipeStore.applyBrewParameters(
                        recipeID: recipeID,
                        doseGrams: dose,
                        ratio: ratio
                    )
                    coordinator.syncRecipeAndSettings()
                    selectedTab = .brew
                }
            )
            .tabItem {
                Label("Calculator", systemImage: "scalemass.fill")
            }
            .tag(AppTab.calculator)
        }
        .sheet(isPresented: $showingScaleSheet) {
            ScaleConnectionSheet(scaleService: coordinator.scaleService)
        }
        .sheet(isPresented: $showingSettingsSheet) {
            SettingsSheet(settings: coordinator.settings) {
                coordinator.syncRecipeAndSettings()
            }
        }
        .onChange(of: coordinator.recipeStore.recipes) { _, _ in
            coordinator.syncRecipeAndSettings()
        }
    }
}
