import SwiftUI

enum AppTab: Hashable {
    case brew
    case recipes
    case calculator
}

struct ContentView: View {
    @Bindable var coordinator: BrewCoordinator
    @Environment(\.locale) private var locale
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
                Label(L10n.text("tab.brew", locale: locale), systemImage: "cup.and.saucer.fill")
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
                Label(L10n.text("tab.recipes", locale: locale), systemImage: "list.bullet.rectangle.portrait")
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
                Label(L10n.text("tab.calculator", locale: locale), systemImage: "scalemass.fill")
            }
            .tag(AppTab.calculator)
        }
        .tint(BrewTheme.accent)
        .sheet(isPresented: $showingScaleSheet) {
            ScaleConnectionSheet(scaleService: coordinator.scaleService)
                .tint(BrewTheme.accent)
                .preferredColorScheme(.light)
                .environment(\.locale, coordinator.settings.appLanguage.locale)
        }
        .sheet(isPresented: $showingSettingsSheet) {
            SettingsSheet(
                settings: coordinator.settings,
                onSettingsChanged: {
                    coordinator.syncRecipeAndSettings()
                },
                onPreviewTargetFeedback: {
                    coordinator.previewTargetReachedFeedback()
                }
            )
            .tint(BrewTheme.accent)
            .preferredColorScheme(.light)
            .environment(\.locale, coordinator.settings.appLanguage.locale)
        }
        .onChange(of: coordinator.recipeStore.recipes) { _, _ in
            coordinator.syncRecipeAndSettings()
        }
    }
}
