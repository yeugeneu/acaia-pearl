import SwiftUI

@main
struct AcaiaPearlBrewApp: App {
    @State private var coordinator: BrewCoordinator

    init() {
        let scaleService = ScaleService()
        let recipeStore = RecipeStore()
        let settings = AppSettings()
        _coordinator = State(
            initialValue: BrewCoordinator(
                scaleService: scaleService,
                recipeStore: recipeStore,
                settings: settings
            )
        )
    }

    var body: some Scene {
        WindowGroup {
            ContentView(coordinator: coordinator)
                .tint(Color("AccentColor"))
        }
    }
}
