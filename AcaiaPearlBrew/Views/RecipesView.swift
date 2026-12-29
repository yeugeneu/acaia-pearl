import SwiftUI

struct RecipesView: View {
    @Bindable var recipeStore: RecipeStore
    let onSelectForBrew: (BrewRecipe) -> Void

    @State private var editingRecipe: BrewRecipe?
    @State private var creatingNewRecipe = false

    var body: some View {
        NavigationStack {
            List {
                let builtIn = recipeStore.recipes.filter(\.isBuiltIn)
                let custom = recipeStore.recipes.filter { !$0.isBuiltIn }

                if !custom.isEmpty {
                    Section("Custom Recipes") {
                        ForEach(custom) { recipe in
                            recipeRow(recipe)
                        }
                    }
                }

                Section("Curated Pour-Over Recipes") {
                    ForEach(builtIn) { recipe in
                        recipeRow(recipe)
                    }
                }
            }
            .navigationTitle("Recipes")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        creatingNewRecipe = true
                    } label: {
                        Label("New Recipe", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $creatingNewRecipe) {
                RecipeEditorView(recipe: nil) { saved in
                    recipeStore.saveCustomRecipe(saved)
                    onSelectForBrew(saved)
                }
            }
            .sheet(item: $editingRecipe) { recipe in
                RecipeEditorView(recipe: recipe) { saved in
                    recipeStore.saveCustomRecipe(saved)
                }
            }
        }
    }

    private func recipeRow(_ recipe: BrewRecipe) -> some View {
        let isSelected = recipe.id == recipeStore.selectedRecipeID
        let totalWater = Int(recipe.defaultTotalWaterGrams.rounded())

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: recipe.method.systemImage)
                    .font(.body)
                    .foregroundStyle(Color("AccentColor"))
                    .frame(width: 32, height: 32)
                    .background(Color("AccentColor").opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(recipe.name)
                            .font(.headline)
                        if isSelected {
                            Text("Active")
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color("AccentColor").opacity(0.18), in: Capsule())
                                .foregroundStyle(Color("AccentColor"))
                        }
                    }
                    Text("\(recipe.method.rawValue)  •  \(Int(recipe.defaultDoseGrams.rounded()))g → \(totalWater)g  •  \(BrewCoordinator.formatTime(recipe.totalDurationSeconds))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }

            if !recipe.notes.isEmpty {
                Text(recipe.notes)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            HStack(spacing: 10) {
                Button {
                    onSelectForBrew(recipe)
                } label: {
                    Label("Brew", systemImage: "play.fill")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                if recipe.isBuiltIn {
                    Button {
                        let copy = recipeStore.duplicateRecipe(recipe)
                        editingRecipe = copy
                    } label: {
                        Label("Customize", systemImage: "doc.on.doc")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                } else {
                    Button {
                        editingRecipe = recipe
                    } label: {
                        Label("Edit", systemImage: "pencil")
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
