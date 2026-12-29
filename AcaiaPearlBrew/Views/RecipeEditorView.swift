import SwiftUI

struct RecipeEditorView: View {
    let existingRecipe: BrewRecipe?
    let onSave: (BrewRecipe) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    @State private var name: String
    @State private var method: BrewMethod
    @State private var doseGrams: Double
    @State private var ratio: Double
    @State private var waterTemp: Int
    @State private var grindSize: String
    @State private var notes: String
    @State private var stages: [EditableStage]

    struct EditableStage: Identifiable, Equatable {
        let id: UUID
        var name: String
        var kind: PourStageKind
        /// Relative weight share (automatically normalized when scaling).
        var percent: Double
        var durationSeconds: Int
        var note: String
    }

    init(recipe: BrewRecipe?, onSave: @escaping (BrewRecipe) -> Void) {
        self.existingRecipe = recipe
        self.onSave = onSave

        if let recipe {
            _name = State(initialValue: recipe.name)
            _method = State(initialValue: recipe.method)
            _doseGrams = State(initialValue: recipe.defaultDoseGrams)
            _ratio = State(initialValue: recipe.defaultRatio)
            _waterTemp = State(initialValue: recipe.waterTemperatureCelsius)
            _grindSize = State(initialValue: recipe.grindSizeDescription)
            _notes = State(initialValue: recipe.notes)
            _stages = State(initialValue: recipe.stages.map {
                EditableStage(
                    id: $0.id,
                    name: $0.name,
                    kind: $0.kind,
                    percent: ($0.waterFraction * 100.0).rounded(),
                    durationSeconds: Int($0.durationSeconds.rounded()),
                    note: $0.note
                )
            })
        } else {
            _name = State(initialValue: "My Pour-Over")
            _method = State(initialValue: .v60)
            _doseGrams = State(initialValue: 16)
            _ratio = State(initialValue: 16.0)
            _waterTemp = State(initialValue: 94)
            _grindSize = State(initialValue: "Medium-Fine")
            _notes = State(initialValue: "")
            _stages = State(initialValue: [
                EditableStage(id: UUID(), name: "Bloom", kind: .bloom, percent: 20, durationSeconds: 45, note: ""),
                EditableStage(id: UUID(), name: "Pour 1", kind: .pour, percent: 40, durationSeconds: 45, note: ""),
                EditableStage(id: UUID(), name: "Final Pour", kind: .pour, percent: 40, durationSeconds: 45, note: ""),
                EditableStage(id: UUID(), name: "Drawdown", kind: .drawdown, percent: 0, durationSeconds: 45, note: ""),
            ])
        }
    }

    private var previewRecipe: BrewRecipe {
        BrewRecipe(
            id: existingRecipe?.id ?? UUID(),
            name: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? L10n.text("method.custom", locale: locale)
                : name,
            author: "Custom",
            method: method,
            defaultDoseGrams: doseGrams,
            defaultRatio: ratio,
            waterTemperatureCelsius: waterTemp,
            grindSizeDescription: grindSize,
            notes: notes,
            stages: stages.map {
                PourStage(
                    id: $0.id,
                    name: $0.name.isEmpty ? $0.kind.localizedName(in: locale) : $0.name,
                    kind: $0.kind,
                    waterFraction: $0.kind.addsWater ? max(0, $0.percent) / 100.0 : 0,
                    durationSeconds: TimeInterval(max(5, $0.durationSeconds)),
                    note: $0.note
                )
            },
            isBuiltIn: false
        )
    }

    var body: some View {
        let previewStages = previewRecipe.scaledStages(doseGrams: doseGrams, ratio: ratio)
        let totalWater = Int(RatioCalculator.waterGrams(forDose: doseGrams, ratio: ratio).rounded())

        NavigationStack {
            Form {
                Section(L10n.text("editor.section.details", locale: locale)) {
                    TextField(L10n.text("editor.recipeName", locale: locale), text: $name)
                    Picker(L10n.text("editor.brewer", locale: locale), selection: $method) {
                        ForEach(BrewMethod.allCases) { item in
                            Text(item.localizedName(in: locale)).tag(item)
                        }
                    }
                    TextField(L10n.text("editor.grindSize", locale: locale), text: $grindSize)
                    Stepper(
                        L10n.format("editor.waterTempFormat", locale: locale, waterTemp),
                        value: $waterTemp,
                        in: 80...100
                    )
                }
                .listRowBackground(BrewTheme.cardSurface)

                Section(L10n.format("editor.section.doseRatioFormat", locale: locale, totalWater)) {
                    Stepper(
                        L10n.format("editor.coffeeDoseFormat", locale: locale, String(format: "%.1f", doseGrams)),
                        value: $doseGrams,
                        in: RatioCalculator.minDoseGrams...RatioCalculator.maxDoseGrams,
                        step: 0.5
                    )
                    Stepper(
                        L10n.format("editor.ratioFormat", locale: locale, String(format: "%.1f", ratio)),
                        value: $ratio,
                        in: RatioCalculator.minRatio...RatioCalculator.maxRatio,
                        step: 0.5
                    )
                }
                .listRowBackground(BrewTheme.cardSurface)

                Section {
                    ForEach($stages) { $stage in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                TextField(L10n.text("editor.stageName", locale: locale), text: $stage.name)
                                    .font(.headline)
                                Picker("", selection: $stage.kind) {
                                    ForEach(PourStageKind.allCases) { kind in
                                        Text(kind.localizedName(in: locale)).tag(kind)
                                    }
                                }
                                .labelsHidden()
                            }

                            HStack {
                                if stage.kind.addsWater {
                                    Stepper(
                                        L10n.format("editor.shareFormat", locale: locale, Int(stage.percent)),
                                        value: $stage.percent,
                                        in: 5...100,
                                        step: 5
                                    )
                                    .font(.caption)
                                } else {
                                    Text(L10n.text("editor.noWaterAdded", locale: locale))
                                        .font(.caption)
                                        .foregroundStyle(BrewTheme.secondaryText)
                                }
                            }

                            Stepper(
                                L10n.format("editor.durationFormat", locale: locale, stage.durationSeconds),
                                value: $stage.durationSeconds,
                                in: 5...180,
                                step: 5
                            )
                            .font(.caption)

                            TextField(L10n.text("editor.coachingCuePlaceholder", locale: locale), text: $stage.note)
                                .font(.caption)
                                .foregroundStyle(BrewTheme.secondaryText)
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { offsets in
                        if stages.count > 1 {
                            stages.remove(atOffsets: offsets)
                        }
                    }

                    Button {
                        stages.append(
                            EditableStage(
                                id: UUID(),
                                name: "\(L10n.text("stageKind.pour", locale: locale)) \(stages.count + 1)",
                                kind: .pour,
                                percent: 25,
                                durationSeconds: 30,
                                note: ""
                            )
                        )
                    } label: {
                        Label(L10n.text("editor.addStage", locale: locale), systemImage: "plus.circle")
                    }
                } header: {
                    Text(L10n.text("editor.section.stages", locale: locale))
                } footer: {
                    Text(L10n.format("editor.stagesFooterFormat", locale: locale, totalWater))
                }
                .listRowBackground(BrewTheme.cardSurface)

                Section(L10n.text("editor.section.preview", locale: locale)) {
                    ForEach(previewStages) { scaled in
                        HStack {
                            Text(scaled.stage.displayName(in: locale))
                                .font(.subheadline)
                                .foregroundStyle(BrewTheme.primaryText)
                            Spacer()
                            if scaled.stage.kind.addsWater {
                                Text("\(Int(scaled.cumulativeTargetGrams.rounded())) g (+\(Int(scaled.stageWaterGrams.rounded())) g)")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(BrewTheme.secondaryText)
                            } else {
                                Text(BrewCoordinator.formatTime(scaled.endTimeSeconds))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(BrewTheme.secondaryText)
                            }
                        }
                    }
                }
                .listRowBackground(BrewTheme.cardSurface)

                Section(L10n.text("editor.section.notes", locale: locale)) {
                    TextField(L10n.text("editor.notesPlaceholder", locale: locale), text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
                .listRowBackground(BrewTheme.cardSurface)
            }
            .scrollContentBackground(.hidden)
            .background(BrewTheme.canvasBackground)
            .navigationTitle(
                existingRecipe == nil
                    ? L10n.text("nav.newRecipe", locale: locale)
                    : L10n.text("nav.editRecipe", locale: locale)
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text("common.cancel", locale: locale)) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text("common.save", locale: locale)) {
                        onSave(previewRecipe)
                        dismiss()
                    }
                    .disabled(stages.isEmpty)
                }
            }
        }
    }
}
