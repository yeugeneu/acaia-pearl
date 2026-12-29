import SwiftUI

struct RatioCalculatorView: View {
    @Bindable var recipeStore: RecipeStore
    let onApplyAndBrew: (UUID, Double, Double) -> Void

    @State private var selectedRecipeID: UUID
    @State private var doseGrams: Double
    @State private var ratio: Double

    init(
        recipeStore: RecipeStore,
        onApplyAndBrew: @escaping (UUID, Double, Double) -> Void
    ) {
        self.recipeStore = recipeStore
        self.onApplyAndBrew = onApplyAndBrew
        _selectedRecipeID = State(initialValue: recipeStore.selectedRecipeID)
        _doseGrams = State(initialValue: recipeStore.activeDoseGrams)
        _ratio = State(initialValue: recipeStore.activeRatio)
    }

    private var selectedRecipe: BrewRecipe {
        recipeStore.recipes.first(where: { $0.id == selectedRecipeID }) ?? recipeStore.selectedRecipe
    }

    private var totalWaterGrams: Double {
        RatioCalculator.waterGrams(forDose: doseGrams, ratio: ratio)
    }

    private var scaledStages: [ScaledPourStage] {
        selectedRecipe.scaledStages(doseGrams: doseGrams, ratio: ratio)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    summaryCard
                    controlsCard
                    presetsCard
                    scaledPreviewCard
                }
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .safeAreaInset(edge: .bottom) {
                Button {
                    onApplyAndBrew(selectedRecipe.id, doseGrams, ratio)
                } label: {
                    Label(
                        "Brew \(Int(totalWaterGrams.rounded())) g with \(selectedRecipe.name)",
                        systemImage: "cup.and.saucer.fill"
                    )
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .padding(.horizontal)
                .padding(.vertical, 10)
                .background(.ultraThinMaterial)
            }
            .navigationTitle("Ratio Calculator")
            .onChange(of: recipeStore.selectedRecipeID) { _, newValue in
                selectedRecipeID = newValue
                doseGrams = recipeStore.activeDoseGrams
                ratio = recipeStore.activeRatio
            }
        }
    }

    // MARK: - Cards

    private var summaryCard: some View {
        HStack {
            summaryColumn(
                title: "COFFEE",
                value: formatDose(doseGrams),
                unit: "g"
            )
            Spacer()
            Text(":")
                .font(.title.weight(.bold))
                .foregroundStyle(.secondary)
            Spacer()
            summaryColumn(
                title: "RATIO",
                value: "1:\(String(format: "%.1f", ratio))",
                unit: nil
            )
            Spacer()
            Text("=")
                .font(.title.weight(.bold))
                .foregroundStyle(.secondary)
            Spacer()
            summaryColumn(
                title: "WATER",
                value: "\(Int(totalWaterGrams.rounded()))",
                unit: "g",
                highlighted: true
            )
        }
        .padding(18)
        .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func summaryColumn(title: String, value: String, unit: String?, highlighted: Bool = false) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(value)
                    .font(.title2.weight(.bold).monospacedDigit())
                    .foregroundStyle(highlighted ? Color("AccentColor") : .primary)
                if let unit {
                    Text(unit)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var controlsCard: some View {
        VStack(spacing: 18) {
            // Coffee Dose Slider
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Coffee Dose")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Stepper(
                        "\(formatDose(doseGrams)) g",
                        value: $doseGrams,
                        in: RatioCalculator.minDoseGrams...RatioCalculator.maxDoseGrams,
                        step: 0.5
                    )
                    .labelsHidden()
                    Text("\(formatDose(doseGrams)) g")
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .frame(width: 56, alignment: .trailing)
                }
                Slider(
                    value: $doseGrams,
                    in: RatioCalculator.minDoseGrams...60.0,
                    step: 0.5
                )
            }

            Divider()

            // Ratio Slider
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Brew Ratio")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Stepper(
                        "1:\(String(format: "%.1f", ratio))",
                        value: $ratio,
                        in: RatioCalculator.minRatio...RatioCalculator.maxRatio,
                        step: 0.1
                    )
                    .labelsHidden()
                    Text("1:\(String(format: "%.1f", ratio))")
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .frame(width: 56, alignment: .trailing)
                }
                Slider(
                    value: $ratio,
                    in: 12.0...20.0,
                    step: 0.1
                )
            }

            Divider()

            // Target Water Direct Adjuster (recalculates dose keeping ratio constant)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Target Water")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    HStack(spacing: 6) {
                        ForEach([250, 300, 400, 500], id: \.self) { water in
                            Button("\(water)g") {
                                doseGrams = RatioCalculator.doseGrams(forWater: Double(water), ratio: ratio)
                            }
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var presetsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Ratio Presets")
                .font(.subheadline.weight(.semibold))

            HStack(spacing: 8) {
                ForEach(RatioPreset.all) { preset in
                    let isSelected = abs(ratio - preset.ratio) < 0.05
                    Button {
                        ratio = preset.ratio
                    } label: {
                        VStack(spacing: 2) {
                            Text(preset.label)
                                .font(.caption.weight(.bold).monospacedDigit())
                            Text(preset.description)
                                .font(.caption2)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.bordered)
                    .tint(isSelected ? Color("AccentColor") : .secondary)
                }
            }
        }
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var scaledPreviewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Auto-Scaled Pour Steps")
                    .font(.headline)
                Spacer()
                Picker("Recipe", selection: $selectedRecipeID) {
                    ForEach(recipeStore.recipes) { recipe in
                        Text(recipe.name).tag(recipe.id)
                    }
                }
                .pickerStyle(.menu)
            }

            ForEach(scaledStages) { stage in
                HStack {
                    Image(systemName: stage.stage.kind.systemImage)
                        .font(.caption)
                        .foregroundStyle(Color("AccentColor"))
                        .frame(width: 22)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(stage.stage.name)
                            .font(.subheadline.weight(.medium))
                        Text("\(BrewCoordinator.formatTime(stage.startTimeSeconds)) – \(BrewCoordinator.formatTime(stage.endTimeSeconds))")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    if stage.stage.kind.addsWater {
                        VStack(alignment: .trailing, spacing: 1) {
                            Text("\(Int(stage.cumulativeTargetGrams.rounded())) g")
                                .font(.subheadline.weight(.bold).monospacedDigit())
                            Text("pour +\(Int(stage.stageWaterGrams.rounded())) g")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Text(stage.stage.kind.rawValue)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func formatDose(_ dose: Double) -> String {
        dose.truncatingRemainder(dividingBy: 1) == 0
            ? String(format: "%.0f", dose)
            : String(format: "%.1f", dose)
    }
}
