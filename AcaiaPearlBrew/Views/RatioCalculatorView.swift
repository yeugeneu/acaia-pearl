import SwiftUI

struct RatioCalculatorView: View {
    @Bindable var recipeStore: RecipeStore
    let onApplyAndBrew: (UUID, Double, Double) -> Void
    @Environment(\.locale) private var locale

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
            .background(BrewTheme.canvasBackground.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) {
                Button {
                    onApplyAndBrew(selectedRecipe.id, doseGrams, ratio)
                } label: {
                    Label(
                        L10n.format(
                            "calc.applyButtonFormat",
                            locale: locale,
                            Int(totalWaterGrams.rounded()),
                            selectedRecipe.displayName(in: locale)
                        ),
                        systemImage: "cup.and.saucer.fill"
                    )
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .padding(.horizontal)
                .padding(.vertical, 10)
                .background(BrewTheme.cardSurface.opacity(0.95))
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(BrewTheme.cardBorder)
                        .frame(height: 1)
                }
            }
            .navigationTitle(L10n.text("nav.calculator", locale: locale))
            .toolbarBackground(BrewTheme.canvasBackground, for: .navigationBar)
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
                title: L10n.text("calc.coffee", locale: locale),
                value: formatDose(doseGrams),
                unit: "g"
            )
            Spacer()
            Text(":")
                .font(.title.weight(.bold))
                .foregroundStyle(BrewTheme.secondaryText)
            Spacer()
            summaryColumn(
                title: L10n.text("calc.ratio", locale: locale),
                value: "1:\(String(format: "%.1f", ratio))",
                unit: nil
            )
            Spacer()
            Text("=")
                .font(.title.weight(.bold))
                .foregroundStyle(BrewTheme.secondaryText)
            Spacer()
            summaryColumn(
                title: L10n.text("calc.water", locale: locale),
                value: "\(Int(totalWaterGrams.rounded()))",
                unit: "g",
                highlighted: true
            )
        }
        .cozyCard(cornerRadius: 20, padding: 18, hero: true)
    }

    private func summaryColumn(title: String, value: String, unit: String?, highlighted: Bool = false) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption2.weight(.bold))
                .tracking(0.6)
                .foregroundStyle(BrewTheme.secondaryText)
            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(value)
                    .font(.title2.weight(.bold).monospacedDigit())
                    .foregroundStyle(highlighted ? BrewTheme.accent : BrewTheme.primaryText)
                if let unit {
                    Text(unit)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(BrewTheme.secondaryText)
                }
            }
        }
    }

    private var controlsCard: some View {
        VStack(spacing: 18) {
            // Coffee Dose Slider
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(L10n.text("calc.coffeeDose", locale: locale))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(BrewTheme.primaryText)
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
                        .foregroundStyle(BrewTheme.primaryText)
                        .frame(width: 56, alignment: .trailing)
                }
                Slider(
                    value: $doseGrams,
                    in: RatioCalculator.minDoseGrams...60.0,
                    step: 0.5
                )
                .tint(BrewTheme.accent)
            }

            Divider().overlay(BrewTheme.cardBorder)

            // Ratio Slider
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(L10n.text("calc.brewRatio", locale: locale))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(BrewTheme.primaryText)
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
                        .foregroundStyle(BrewTheme.primaryText)
                        .frame(width: 56, alignment: .trailing)
                }
                Slider(
                    value: $ratio,
                    in: 12.0...20.0,
                    step: 0.1
                )
                .tint(BrewTheme.accent)
            }

            Divider().overlay(BrewTheme.cardBorder)

            // Target Water Direct Adjuster (recalculates dose keeping ratio constant)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(L10n.text("calc.targetWater", locale: locale))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(BrewTheme.primaryText)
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
        .cozyCard(cornerRadius: 18, padding: 16)
    }

    private var presetsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.text("calc.ratioPresets", locale: locale))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(BrewTheme.primaryText)

            HStack(spacing: 8) {
                ForEach(RatioPreset.all) { preset in
                    let isSelected = abs(ratio - preset.ratio) < 0.05
                    Button {
                        ratio = preset.ratio
                    } label: {
                        VStack(spacing: 2) {
                            Text(preset.label)
                                .font(.caption.weight(.bold).monospacedDigit())
                            Text(preset.localizedDescription(in: locale))
                                .font(.caption2)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.bordered)
                    .tint(isSelected ? BrewTheme.accent : BrewTheme.secondaryText)
                }
            }
        }
        .cozyCard(cornerRadius: 18, padding: 16)
    }

    private var scaledPreviewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(L10n.text("calc.scaledSteps", locale: locale))
                    .font(.headline)
                    .foregroundStyle(BrewTheme.primaryText)
                Spacer()
                Picker("", selection: $selectedRecipeID) {
                    ForEach(recipeStore.recipes) { recipe in
                        Text(recipe.displayName(in: locale)).tag(recipe.id)
                    }
                }
                .pickerStyle(.menu)
            }

            ForEach(scaledStages) { stage in
                HStack {
                    Image(systemName: stage.stage.kind.systemImage)
                        .font(.caption)
                        .foregroundStyle(BrewTheme.accent)
                        .frame(width: 22)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(stage.stage.displayName(in: locale))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(BrewTheme.primaryText)
                        Text("\(BrewCoordinator.formatTime(stage.startTimeSeconds)) – \(BrewCoordinator.formatTime(stage.endTimeSeconds))")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(BrewTheme.secondaryText)
                    }

                    Spacer()

                    if stage.stage.kind.addsWater {
                        VStack(alignment: .trailing, spacing: 1) {
                            Text("\(Int(stage.cumulativeTargetGrams.rounded())) g")
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundStyle(BrewTheme.primaryText)
                            Text(L10n.format("calc.pourDeltaFormat", locale: locale, Int(stage.stageWaterGrams.rounded())))
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(BrewTheme.secondaryText)
                        }
                    } else {
                        Text(stage.stage.kind.localizedName(in: locale))
                            .font(.caption)
                            .foregroundStyle(BrewTheme.secondaryText)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .cozyCard(cornerRadius: 18, padding: 16)
    }

    private func formatDose(_ dose: Double) -> String {
        dose.truncatingRemainder(dividingBy: 1) == 0
            ? String(format: "%.0f", dose)
            : String(format: "%.1f", dose)
    }
}
