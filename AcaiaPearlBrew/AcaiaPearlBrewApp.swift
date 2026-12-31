import SwiftData
import SwiftUI

@main
struct AcaiaPearlBrewApp: App {
    private let modelContainer: ModelContainer
    @State private var coordinator: BrewCoordinator
    @State private var showingLaunchSplash = true

    init() {
        let container: ModelContainer
        do {
            container = try BrewHistoryStore.makeContainer(inMemory: false)
        } catch {
            // Fall back to an in-memory container if on-disk store initialization ever fails.
            container = try! BrewHistoryStore.makeContainer(inMemory: true)
        }
        self.modelContainer = container

        let scaleService = ScaleService()
        let recipeStore = RecipeStore()
        let settings = AppSettings()
        let historyStore = BrewHistoryStore(modelContext: container.mainContext)
        _coordinator = State(
            initialValue: BrewCoordinator(
                scaleService: scaleService,
                recipeStore: recipeStore,
                settings: settings,
                historyStore: historyStore
            )
        )
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView(coordinator: coordinator)

                if showingLaunchSplash {
                    LaunchSplashView()
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .tint(BrewTheme.accent)
            .preferredColorScheme(.light)
            .environment(\.locale, coordinator.settings.appLanguage.locale)
            .task {
                try? await Task.sleep(for: .milliseconds(750))
                withAnimation(.easeOut(duration: 0.35)) {
                    showingLaunchSplash = false
                }
            }
        }
        .modelContainer(modelContainer)
    }
}

/// Seamless SwiftUI handoff matching the native `UILaunchScreen` (`LaunchBackground` + centered `LaunchIcon`)
/// before softly fading into the main pour-over interface.
private struct LaunchSplashView: View {
    var body: some View {
        ZStack {
            Color("LaunchBackground")
                .ignoresSafeArea()

            Image("LaunchIcon")
                .resizable()
                .scaledToFit()
                .frame(width: 180, height: 180)
                .shadow(color: BrewTheme.cardShadow, radius: 16, x: 0, y: 8)
        }
        .accessibilityHidden(true)
    }
}
