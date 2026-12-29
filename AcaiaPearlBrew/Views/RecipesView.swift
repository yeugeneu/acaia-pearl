import SwiftUI

struct RecipesView: View {
    @Bindable var recipeStore: RecipeStore
    let onSelectForBrew: (BrewRecipe) -> Void
    @Environment(\.locale) private var locale

    @State private var editingRecipe: BrewRecipe?
    @State private var creatingNewRecipe = false

    var body: some View {
        NavigationStack {
            List {
                let builtIn = recipeStore.recipes.filter(\.isBuiltIn)
                let custom = recipeStore.recipes.filter { !$0.isBuiltIn }

                if !custom.isEmpty {
                    Section(L10n.text("recipes.section.custom", locale: locale)) {
                        ForEach(custom) { recipe in
                            recipeRow(recipe)
                        }
                    }
                    .listRowBackground(BrewTheme.cardSurface)
                }

                Section(L10n.text("recipes.section.curated", locale: locale)) {
                    ForEach(builtIn) { recipe in
                        recipeRow(recipe)
                    }
                }
                .listRowBackground(BrewTheme.cardSurface)
            }
            .scrollContentBackground(.hidden)
            .background(BrewTheme.canvasBackground)
            .navigationTitle(L10n.text("nav.recipes", locale: locale))
            .toolbarBackground(BrewTheme.canvasBackground, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        creatingNewRecipe = true
                    } label: {
                        Label(L10n.text("nav.newRecipe", locale: locale), systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $creatingNewRecipe) {
                RecipeEditorView(recipe: nil) { saved in
                    recipeStore.saveCustomRecipe(saved)
                    onSelectForBrew(saved)
                }
                .tint(BrewTheme.accent)
                .preferredColorScheme(.light)
                .environment(\.locale, locale)
            }
            .sheet(item: $editingRecipe) { recipe in
                RecipeEditorView(recipe: recipe) { saved in
                    recipeStore.saveCustomRecipe(saved)
                }
                .tint(BrewTheme.accent)
                .preferredColorScheme(.light)
                .environment(\.locale, locale)
            }
        }
    }

    private func recipeRow(_ recipe: BrewRecipe) -> some View {
        let isSelected = recipe.id == recipeStore.selectedRecipeID
        let totalWater = Int(recipe.defaultTotalWaterGrams.rounded())
        let notes = recipe.displayNotes(in: locale)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: recipe.method.systemImage)
                    .font(.body)
                    .foregroundStyle(BrewTheme.accent)
                    .frame(width: 34, height: 34)
                    .background(BrewTheme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(recipe.displayName(in: locale))
                            .font(.headline)
                            .foregroundStyle(BrewTheme.primaryText)
                        if isSelected {
                            Text(L10n.text("recipes.activeBadge", locale: locale))
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(BrewTheme.accent.opacity(0.18), in: Capsule())
                                .foregroundStyle(BrewTheme.accent)
                        }
                    }
                    Text("\(recipe.method.localizedName(in: locale))  •  \(Int(recipe.defaultDoseGrams.rounded()))g → \(totalWater)g  •  \(BrewCoordinator.formatTime(recipe.totalDurationSeconds))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(BrewTheme.secondaryText)
                }

                Spacer()
            }

            if !notes.isEmpty {
                Text(notes)
                    .font(.caption)
                    .foregroundStyle(BrewTheme.secondaryText)
                    .lineLimit(2)
            }

            HStack(spacing: 10) {
                Button {
                    onSelectForBrew(recipe)
                } label: {
                    Label(L10n.text("recipes.brewButton", locale: locale), systemImage: "play.fill")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                if recipe.isBuiltIn {
                    Button {
                        let copy = recipeStore.duplicateRecipe(recipe, locale: locale)
                        editingRecipe = copy
                    } label: {
                        Label(L10n.text("recipes.customizeButton", locale: locale), systemImage: "doc.on.doc")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                } else {
                    Button {
                        editingRecipe = recipe
                    } label: {
                        Label(L10n.text("recipes.editButton", locale: locale), systemImage: "pencil")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Button(role: .destructive) {
                        recipeStore.deleteRecipe(id: recipe.id)
                    } label: {
                        Image(systemName: "trash")
                            .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
            .padding(.top, 2)
        }
        .padding(.vertical, 4)
    }
}
