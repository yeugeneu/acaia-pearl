import Charts
import SwiftData
import SwiftUI

struct BrewRecordDetailView: View {
    @Bindable var record: BrewRecord
    let recipeStore: RecipeStore
    let onBrewAgain: (BrewRecord) -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    @State private var showingEditor = false
    @State private var showingDeleteConfirm = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                heroSummaryCard
                if record.samples.count >= 2 {
                    pourCurveCard
                }
                tastingDetailsCard
                brewAgainButton
            }
            .padding(.horizontal)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(BrewTheme.canvasBackground.ignoresSafeArea())
        .navigationTitle(record.primaryHeadline(in: locale))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(BrewTheme.canvasBackground, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(L10n.text("history.edit", locale: locale)) {
                    showingEditor = true
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .destructive) {
                    showingDeleteConfirm = true
                } label: {
                    Image(systemName: "trash")
                        .foregroundStyle(BrewTheme.secondaryText)
                }
                .accessibilityLabel(L10n.text("history.delete", locale: locale))
            }
        }
        .sheet(isPresented: $showingEditor) {
            BrewRecordEditorSheet(record: record, recipeStore: recipeStore)
                .tint(BrewTheme.accent)
                .preferredColorScheme(.light)
                .environment(\.locale, locale)
        }
        .confirmationDialog(
            L10n.text("history.deleteConfirmTitle", locale: locale),
            isPresented: $showingDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button(L10n.text("history.delete", locale: locale), role: .destructive) {
                modelContext.delete(record)
                try? modelContext.save()
                dismiss()
            }
            Button(L10n.text("common.cancel", locale: locale), role: .cancel) {}
        } message: {
            Text(L10n.text("history.deleteConfirmMessage", locale: locale))
        }
    }

    // MARK: - Hero Summary Card

    private var heroSummaryCard: some View {
        let delta = record.waterDeltaGrams
        let deltaString = String(format: "%+.1f g", delta)

        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: record.method.systemImage)
                    .font(.title3)
                    .foregroundStyle(BrewTheme.accent)
                    .frame(width: 42, height: 42)
                    .background(BrewTheme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(record.displayRecipeName(in: locale))
                            .font(.headline)
                            .foregroundStyle(BrewTheme.primaryText)
                        if record.usedSimulatedScale {
                            Text(L10n.text("history.simulatedBadge", locale: locale))
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(BrewTheme.elevatedSurface, in: Capsule())
                                .foregroundStyle(BrewTheme.secondaryText)
                        }
                    }

                    Text("\(record.method.localizedName(in: locale))  •  \(formattedDate(record.brewedAt))")
                        .font(.caption)
                        .foregroundStyle(BrewTheme.secondaryText)
                }

                Spacer()
            }

            Divider().overlay(BrewTheme.cardBorder)

            // Interactive 5-star quick rating bar
            HStack {
                Text(L10n.text("history.rating", locale: locale))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(BrewTheme.secondaryText)
                Spacer()
                StarRatingPicker(rating: Binding(
                    get: { record.rating },
                    set: { newValue in
                        record.rating = newValue
                        try? modelContext.save()
                    }
                ))
            }

            Divider().overlay(BrewTheme.cardBorder)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                metricCell(
                    title: L10n.text("history.metric.dose", locale: locale),
                    value: "\(formatWeight(record.doseGrams)) g",
                    subtitle: nil
                )
                metricCell(
                    title: L10n.text("history.metric.water", locale: locale),
                    value: "\(String(format: "%.1f", record.actualWaterGrams)) g",
                    subtitle: record.targetWaterGrams > 0
                        ? L10n.format("history.metric.targetDeltaFormat", locale: locale, Int(record.targetWaterGrams.rounded()), deltaString)
                        : nil
                )
                metricCell(
                    title: L10n.text("history.metric.time", locale: locale),
                    value: BrewCoordinator.formatTime(record.totalTimeSeconds),
                    subtitle: nil
                )
                metricCell(
                    title: L10n.text("history.metric.ratio", locale: locale),
                    value: String(format: "1:%.1f", record.actualRatio),
                    subtitle: L10n.format("history.metric.targetRatioFormat", locale: locale, String(format: "%.1f", record.targetRatio))
                )
                metricCell(
                    title: L10n.text("history.metric.temp", locale: locale),
                    value: "\(record.waterTemperatureCelsius)°C",
                    subtitle: nil
                )
                metricCell(
                    title: L10n.text("history.metric.grind", locale: locale),
                    value: record.grindSize.isEmpty ? "—" : record.grindSize,
                    subtitle: nil
                )
            }
        }
        .cozyCard(cornerRadius: 20, padding: 18, hero: true)
    }

    private func metricCell(title: String, value: String, subtitle: String?) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(BrewTheme.secondaryText)
            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(BrewTheme.primaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            if let subtitle {
                Text(subtitle)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(BrewTheme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(BrewTheme.elevatedSurface.opacity(0.65), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Pour Curve Card

    private var pourCurveCard: some View {
        let samples = record.samples
        let maxWeight = max(
            record.targetWaterGrams,
            samples.map(\.weightGrams).max() ?? 0
        )

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(L10n.text("history.pourCurve", locale: locale), systemImage: "chart.xyaxis.line")
                    .font(.headline)
                    .foregroundStyle(BrewTheme.primaryText)
                Spacer()
                Text("\(Int(record.targetWaterGrams.rounded())) g")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(BrewTheme.targetReachedAccent)
            }

            Chart {
                if record.targetWaterGrams > 0 {
                    RuleMark(y: .value("Target", record.targetWaterGrams))
                        .foregroundStyle(BrewTheme.targetReachedAccent.opacity(0.75))
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                }

                ForEach(Array(samples.enumerated()), id: \.offset) { _, point in
                    AreaMark(
                        x: .value("Time", point.elapsedSeconds),
                        y: .value("Weight", point.weightGrams)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [BrewTheme.accent.opacity(0.28), BrewTheme.accent.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.monotone)

                    LineMark(
                        x: .value("Time", point.elapsedSeconds),
                        y: .value("Weight", point.weightGrams)
                    )
                    .foregroundStyle(BrewTheme.accent)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .interpolationMethod(.monotone)
                }
            }
            .chartYScale(domain: 0...max(10, maxWeight * 1.1))
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        .foregroundStyle(BrewTheme.cardBorder)
                    AxisValueLabel {
                        if let seconds = value.as(Double.self) {
                            Text(BrewCoordinator.formatTime(seconds))
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(BrewTheme.secondaryText)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        .foregroundStyle(BrewTheme.cardBorder)
                    AxisValueLabel {
                        if let grams = value.as(Double.self) {
                            Text("\(Int(grams.rounded()))g")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(BrewTheme.secondaryText)
                        }
                    }
                }
            }
            .frame(height: 170)
        }
        .cozyCard(cornerRadius: 18, padding: 16)
    }

    // MARK: - Coffee & Tasting Notes Card

    private var tastingDetailsCard: some View {
        let hasBean = !record.beanName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasRoaster = !record.roaster.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasNotes = !record.tastingNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(L10n.text("history.tastingJournal", locale: locale), systemImage: "note.text")
                    .font(.headline)
                    .foregroundStyle(BrewTheme.primaryText)
                Spacer()
                Button(L10n.text("history.editNotes", locale: locale)) {
                    showingEditor = true
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(BrewTheme.accent)
            }

            if !hasBean && !hasRoaster && !hasNotes {
                Text(L10n.text("history.emptyNotesHint", locale: locale))
                    .font(.subheadline)
                    .foregroundStyle(BrewTheme.secondaryText)
                    .padding(.vertical, 4)
            } else {
                if hasBean {
                    detailRow(label: L10n.text("history.field.bean", locale: locale), value: record.beanName)
                }
                if hasRoaster {
                    detailRow(label: L10n.text("history.field.roaster", locale: locale), value: record.roaster)
                }
                if hasNotes {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L10n.text("history.field.notes", locale: locale))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(BrewTheme.secondaryText)
                        Text(record.tastingNotes)
                            .font(.subheadline)
                            .foregroundStyle(BrewTheme.primaryText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.top, 2)
                }
            }
        }
        .cozyCard(cornerRadius: 18, padding: 16)
    }

    private func detailRow(label: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(BrewTheme.secondaryText)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(BrewTheme.primaryText)
                .multilineTextAlignment(.trailing)
        }
    }

    // MARK: - Brew Again Action

    private var brewAgainButton: some View {
        Button {
            onBrewAgain(record)
        } label: {
            Label(L10n.text("history.brewAgain", locale: locale), systemImage: "play.fill")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
        }
        .buttonStyle(.borderedProminent)
    }

    // MARK: - Formatting Helpers

    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private func formatWeight(_ value: Double) -> String {
        value.truncatingRemainder(dividingBy: 1) == 0
            ? String(format: "%.0f", value)
            : String(format: "%.1f", value)
    }
}

// MARK: - Interactive Star Rating Picker

struct StarRatingPicker: View {
    @Binding var rating: Int
    var starSize: CGFloat = 20

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...5, id: \.self) { star in
                Button {
                    rating = (rating == star) ? 0 : star
                } label: {
                    Image(systemName: star <= rating ? "star.fill" : "star")
                        .font(.system(size: starSize))
                        .foregroundStyle(star <= rating ? BrewTheme.honeyWarning : BrewTheme.londonFog)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Brew Record Editor Sheet (Edit Existing or Log Manual Brew)

struct BrewRecordEditorSheet: View {
    let existingRecord: BrewRecord?
    let recipeStore: RecipeStore

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    @State private var brewedAt: Date
    @State private var selectedRecipeID: UUID?
    @State private var recipeName: String
    @State private var recipeNameLocalizationKey: String?
    @State private var method: BrewMethod
    @State private var doseGrams: Double
    @State private var actualWaterGrams: Double
    @State private var targetWaterGrams: Double
    @State private var targetRatio: Double
    @State private var totalTimeMinutes: Int
    @State private var totalTimeRemainderSeconds: Int
    @State private var waterTemperatureCelsius: Int
    @State private var grindSize: String
    @State private var beanName: String
    @State private var roaster: String
    @State private var rating: Int
    @State private var tastingNotes: String

    init(record: BrewRecord?, recipeStore: RecipeStore) {
        self.existingRecord = record
        self.recipeStore = recipeStore

        if let record {
            let totalSec = max(0, Int(record.totalTimeSeconds.rounded()))
            _brewedAt = State(initialValue: record.brewedAt)
            _selectedRecipeID = State(initialValue: record.recipeID)
            _recipeName = State(initialValue: record.recipeName)
            _recipeNameLocalizationKey = State(initialValue: record.recipeNameLocalizationKey)
            _method = State(initialValue: record.method)
            _doseGrams = State(initialValue: record.doseGrams)
            _actualWaterGrams = State(initialValue: record.actualWaterGrams)
            _targetWaterGrams = State(initialValue: record.targetWaterGrams)
            _targetRatio = State(initialValue: record.targetRatio)
            _totalTimeMinutes = State(initialValue: totalSec / 60)
            _totalTimeRemainderSeconds = State(initialValue: totalSec % 60)
            _waterTemperatureCelsius = State(initialValue: record.waterTemperatureCelsius)
            _grindSize = State(initialValue: record.grindSize)
            _beanName = State(initialValue: record.beanName)
            _roaster = State(initialValue: record.roaster)
            _rating = State(initialValue: record.rating)
            _tastingNotes = State(initialValue: record.tastingNotes)
        } else {
            let recipe = recipeStore.selectedRecipe
            let dose = recipeStore.activeDoseGrams
            let ratio = recipeStore.activeRatio
            let water = RatioCalculator.waterGrams(forDose: dose, ratio: ratio)
            let totalSec = Int(recipe.totalDurationSeconds.rounded())
            _brewedAt = State(initialValue: Date())
            _selectedRecipeID = State(initialValue: recipe.id)
            _recipeName = State(initialValue: recipe.name)
            _recipeNameLocalizationKey = State(initialValue: recipe.nameLocalizationKey)
            _method = State(initialValue: recipe.method)
            _doseGrams = State(initialValue: dose)
            _actualWaterGrams = State(initialValue: water)
            _targetWaterGrams = State(initialValue: water)
            _targetRatio = State(initialValue: ratio)
            _totalTimeMinutes = State(initialValue: totalSec / 60)
            _totalTimeRemainderSeconds = State(initialValue: totalSec % 60)
            _waterTemperatureCelsius = State(initialValue: recipe.waterTemperatureCelsius)
            _grindSize = State(initialValue: recipe.grindSizeDescription)
            _beanName = State(initialValue: "")
            _roaster = State(initialValue: "")
            _rating = State(initialValue: 0)
            _tastingNotes = State(initialValue: "")
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(L10n.text("history.section.coffee", locale: locale)) {
                    TextField(L10n.text("history.placeholder.bean", locale: locale), text: $beanName)
                    TextField(L10n.text("history.placeholder.roaster", locale: locale), text: $roaster)

                    HStack {
                        Text(L10n.text("history.rating", locale: locale))
                        Spacer()
                        StarRatingPicker(rating: $rating, starSize: 22)
                    }
                }
                .listRowBackground(BrewTheme.cardSurface)

                Section(L10n.text("history.section.brewParams", locale: locale)) {
                    if existingRecord == nil {
                        Picker(L10n.text("history.field.recipe", locale: locale), selection: $selectedRecipeID) {
                            ForEach(recipeStore.recipes) { recipe in
                                Text(recipe.displayName(in: locale)).tag(Optional(recipe.id))
                            }
                        }
                        .onChange(of: selectedRecipeID) { _, newID in
                            if let newID, let matched = recipeStore.recipes.first(where: { $0.id == newID }) {
                                recipeName = matched.name
                                recipeNameLocalizationKey = matched.nameLocalizationKey
                                method = matched.method
                                doseGrams = matched.defaultDoseGrams
                                targetRatio = matched.defaultRatio
                                targetWaterGrams = matched.defaultTotalWaterGrams
                                actualWaterGrams = matched.defaultTotalWaterGrams
                                waterTemperatureCelsius = matched.waterTemperatureCelsius
                                grindSize = matched.grindSizeDescription
                                let totalSec = Int(matched.totalDurationSeconds.rounded())
                                totalTimeMinutes = totalSec / 60
                                totalTimeRemainderSeconds = totalSec % 60
                            }
                        }
                    } else {
                        Picker(L10n.text("editor.brewer", locale: locale), selection: $method) {
                            ForEach(BrewMethod.allCases) { item in
                                Text(item.localizedName(in: locale)).tag(item)
                            }
                        }
                    }

                    DatePicker(L10n.text("history.field.date", locale: locale), selection: $brewedAt)

                    Stepper(value: $doseGrams, in: 5...80, step: 0.5) {
                        HStack {
                            Text(L10n.text("history.metric.dose", locale: locale))
                            Spacer()
                            Text(String(format: "%.1f g", doseGrams))
                                .foregroundStyle(BrewTheme.secondaryText)
                                .monospacedDigit()
                        }
                    }

                    Stepper(value: $actualWaterGrams, in: 0...1500, step: 1.0) {
                        HStack {
                            Text(L10n.text("history.metric.water", locale: locale))
                            Spacer()
                            Text(String(format: "%.1f g", actualWaterGrams))
                                .foregroundStyle(BrewTheme.secondaryText)
                                .monospacedDigit()
                        }
                    }

                    HStack {
                        Text(L10n.text("history.metric.time", locale: locale))
                        Spacer()
                        Picker("", selection: $totalTimeMinutes) {
                            ForEach(0...15, id: \.self) { m in
                                Text("\(m)m").tag(m)
                            }
                        }
                        .pickerStyle(.menu)
                        .labelsHidden()

                        Picker("", selection: $totalTimeRemainderSeconds) {
                            ForEach(0..<60, id: \.self) { s in
                                Text(String(format: "%02ds", s)).tag(s)
                            }
                        }
                        .pickerStyle(.menu)
                        .labelsHidden()
                    }

                    Stepper(value: $waterTemperatureCelsius, in: 75...100) {
                        HStack {
                            Text(L10n.text("history.metric.temp", locale: locale))
                            Spacer()
                            Text("\(waterTemperatureCelsius)°C")
                                .foregroundStyle(BrewTheme.secondaryText)
                                .monospacedDigit()
                        }
                    }

                    TextField(L10n.text("history.placeholder.grind", locale: locale), text: $grindSize)
                }
                .listRowBackground(BrewTheme.cardSurface)

                Section(L10n.text("history.field.notes", locale: locale)) {
                    TextField(
                        L10n.text("history.placeholder.notes", locale: locale),
                        text: $tastingNotes,
                        axis: .vertical
                    )
                    .lineLimit(3...6)
                }
                .listRowBackground(BrewTheme.cardSurface)
            }
            .scrollContentBackground(.hidden)
            .background(BrewTheme.canvasBackground)
            .navigationTitle(
                existingRecord == nil
                    ? L10n.text("history.newLogTitle", locale: locale)
                    : L10n.text("history.editLogTitle", locale: locale)
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(BrewTheme.canvasBackground, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text("common.cancel", locale: locale)) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text("common.save", locale: locale)) {
                        saveRecord()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func saveRecord() {
        let totalTime = TimeInterval(totalTimeMinutes * 60 + totalTimeRemainderSeconds)
        let cleanedBean = beanName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedRoaster = roaster.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedGrind = grindSize.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedNotes = tastingNotes.trimmingCharacters(in: .whitespacesAndNewlines)

        if let record = existingRecord {
            record.brewedAt = brewedAt
            record.method = method
            record.doseGrams = doseGrams
            record.actualWaterGrams = actualWaterGrams
            record.totalTimeSeconds = totalTime
            record.waterTemperatureCelsius = waterTemperatureCelsius
            record.grindSize = cleanedGrind
            record.beanName = cleanedBean
            record.roaster = cleanedRoaster
            record.rating = rating
            record.tastingNotes = cleanedNotes
        } else {
            let computedRatio = doseGrams > 0 && actualWaterGrams > 0 ? actualWaterGrams / doseGrams : targetRatio
            let newRecord = BrewRecord(
                brewedAt: brewedAt,
                recipeID: selectedRecipeID,
                recipeName: recipeName,
                recipeNameLocalizationKey: recipeNameLocalizationKey,
                method: method,
                doseGrams: doseGrams,
                targetWaterGrams: targetWaterGrams,
                actualWaterGrams: actualWaterGrams,
                targetRatio: computedRatio,
                totalTimeSeconds: totalTime,
                waterTemperatureCelsius: waterTemperatureCelsius,
                grindSize: cleanedGrind,
                beanName: cleanedBean,
                roaster: cleanedRoaster,
                rating: rating,
                tastingNotes: cleanedNotes,
                usedSimulatedScale: false,
                samples: []
            )
            modelContext.insert(newRecord)
        }

        try? modelContext.save()
    }
}
