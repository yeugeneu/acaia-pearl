import SwiftUI

struct RecipeEditorView: View {
    let existingRecipe: BrewRecipe?
    let onSave: (BrewRecipe) -> Void

    @Environment(\.dismiss) private var dismiss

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
                EditableStage(id: UUID(), name: "Bloom", kind: .bloom, percent: 20, durationSeconds: 45, note: "Wet grounds evenly and swirl."),
                EditableStage(id: UUID(), name: "First Pour", kind: .pour, percent: 40, durationSeconds: 45, note: "Steady spiral pour."),
                EditableStage(id: UUID(), name: "Final Pour", kind: .pour, percent: 40, durationSeconds: 45, note: "Finish at target weight."),
                EditableStage(id: UUID(), name: "Drawdown", kind: .drawdown, percent: 0, durationSeconds: 45, note: "Let drain cleanly."),
            ])
        }
    }

    private var previewRecipe: BrewRecipe {
        BrewRecipe(
            id: existingRecipe?.id ?? UUID(),
            name: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Custom Recipe" : name,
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
                    name: $0.name.isEmpty ? $0.kind.rawValue : $0.name,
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
                Section("Details") {
                    TextField("Recipe Name", text: $name)
                    Picker("Brewer", selection: $method) {
                        ForEach(BrewMethod.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    TextField("Grind Size", text: $grindSize)
                    Stepper("Water Temp: \(waterTemp)°C", value: $waterTemp, in: 80...100)
                }

                Section("Default Dose & Ratio (Target: \(totalWater) g)") {
                    Stepper(
                        "Coffee Dose: \(String(format: "%.1f", doseGrams)) g",
                        value: $doseGrams,
                        in: RatioCalculator.minDoseGrams...RatioCalculator.maxDoseGrams,
                        step: 0.5
                    )
                    Stepper(
                        "Ratio: 1:\(String(format: "%.1f", ratio))",
                        value: $ratio,
                        in: RatioCalculator.minRatio...RatioCalculator.maxRatio,
                        step: 0.5
                    )
                }

                Section {
                    ForEach($stages) { $stage in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                TextField("Stage Name", text: $stage.name)
                                    .font(.headline)
                                Picker("Type", selection: $stage.kind) {
                                    ForEach(PourStageKind.allCases) { kind in
                                        Text(kind.rawValue).tag(kind)
                                    }
                                }
                                .labelsHidden()
                            }

                            HStack {
                                if stage.kind.addsWater {
                                    Stepper("Share: \(Int(stage.percent))%", value: $stage.percent, in: 5...100, step: 5)
                                        .font(.caption)
                                } else {
                                    Text("No water added")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }

                            Stepper("Duration: \(stage.durationSeconds)s", value: $stage.durationSeconds, in: 5...180, step: 5)
                                .font(.caption)

                            TextField("Coaching cue (optional)", text: $stage.note)
                                .font(.caption)
                                .foregroundStyle(.secondary)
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
                                name: "Pour \(stages.count + 1)",
                                kind: .pour,
                                percent: 25,
                                durationSeconds: 30,
                                note: ""
                            )
                        )
                    } label: {
                        Label("Add Pour Stage", systemImage: "plus.circle")
                    }
                } header: {
                    Text("Pour Stages")
                } footer: {
                    Text("Stage water shares are automatically normalized so they always sum cleanly to \(totalWater) g.")
                }

                Section("Scaled Target Preview") {
                    ForEach(previewStages) { scaled in
                        HStack {
                            Text(scaled.stage.name)
                                .font(.subheadline)
                            Spacer()
                            if scaled.stage.kind.addsWater {
                                Text("\(Int(scaled.cumulativeTargetGrams.rounded())) g (+\(Int(scaled.stageWaterGrams.rounded())) g)")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            } else {
                                Text(BrewCoordinator.formatTime(scaled.endTimeSeconds))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                Section("Notes") {
                    TextField("Brewing tips or bean notes", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle(existingRecipe == nil ? "New Recipe" : "Edit Recipe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(previewRecipe)
                        dismiss()
                    }
                    .disabled(stages.isEmpty)
                }
            }
        }
    }
}
