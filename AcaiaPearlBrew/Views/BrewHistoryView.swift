import SwiftData
import SwiftUI

struct BrewHistoryView: View {
    let recipeStore: RecipeStore
    let onBrewAgain: (BrewRecord) -> Void
    let onGoToBrew: () -> Void

    @Query(sort: \BrewRecord.brewedAt, order: .reverse) private var records: [BrewRecord]
    @Environment(\.modelContext) private var modelContext
    @Environment(\.locale) private var locale

    @State private var searchText = ""
    @State private var selectedMethodFilter: BrewMethod?
    @State private var showingManualEntry = false

    private var filteredRecords: [BrewRecord] {
        records.filter { record in
            if let methodFilter = selectedMethodFilter, record.method != methodFilter {
                return false
            }

            let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !query.isEmpty else { return true }
            let lowered = query.lowercased()

            return record.beanName.lowercased().contains(lowered)
                || record.roaster.lowercased().contains(lowered)
                || record.displayRecipeName(in: locale).lowercased().contains(lowered)
                || record.recipeName.lowercased().contains(lowered)
                || record.tastingNotes.lowercased().contains(lowered)
                || record.grindSize.lowercased().contains(lowered)
        }
    }

    private var averageRating: Double? {
        let rated = records.filter { $0.rating > 0 }
        guard !rated.isEmpty else { return nil }
        let sum = rated.reduce(0) { $0 + $1.rating }
        return Double(sum) / Double(rated.count)
    }

    private var totalCoffeeGrams: Double {
        records.reduce(0) { $0 + $1.doseGrams }
    }

    var body: some View {
        NavigationStack {
            Group {
                if records.isEmpty {
                    emptyHistoryView
                } else {
                    historyListView
                }
            }
            .background(BrewTheme.canvasBackground.ignoresSafeArea())
            .navigationTitle(L10n.text("nav.history", locale: locale))
            .toolbarBackground(BrewTheme.canvasBackground, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingManualEntry = true
                    } label: {
                        Label(L10n.text("history.logManual", locale: locale), systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingManualEntry) {
                BrewRecordEditorSheet(record: nil, recipeStore: recipeStore)
                    .tint(BrewTheme.accent)
                    .preferredColorScheme(.light)
                    .environment(\.locale, locale)
            }
        }
    }

    // MARK: - Populated History List

    private var historyListView: some View {
        List {
            Section {
                summaryStatsCard
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)

                methodFilterRow
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }

            if filteredRecords.isEmpty {
                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .font(.title2)
                            .foregroundStyle(BrewTheme.secondaryText)
                        Text(L10n.text("history.noMatches", locale: locale))
                            .font(.subheadline)
                            .foregroundStyle(BrewTheme.secondaryText)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                    .listRowBackground(BrewTheme.cardSurface)
                }
            } else {
                Section {
                    ForEach(filteredRecords) { record in
                        NavigationLink {
                            BrewRecordDetailView(
                                record: record,
                                recipeStore: recipeStore,
                                onBrewAgain: onBrewAgain
                            )
                        } label: {
                            historyRow(record)
                        }
                        .listRowBackground(BrewTheme.cardSurface)
                    }
                    .onDelete(perform: deleteRecords)
                } header: {
                    Text(L10n.format("history.countHeaderFormat", locale: locale, filteredRecords.count))
                        .foregroundStyle(BrewTheme.secondaryText)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .searchable(
            text: $searchText,
            prompt: Text(L10n.text("history.searchPrompt", locale: locale))
        )
    }

    // MARK: - Summary Stats Card

    private var summaryStatsCard: some View {
        HStack {
            statItem(
                title: L10n.text("history.stat.totalBrews", locale: locale),
                value: "\(records.count)"
            )
            Spacer()
            Divider().frame(height: 30).overlay(BrewTheme.cardBorder)
            Spacer()
            statItem(
                title: L10n.text("history.stat.avgRating", locale: locale),
                value: averageRating.map { String(format: "%.1f ★", $0) } ?? "—"
            )
            Spacer()
            Divider().frame(height: 30).overlay(BrewTheme.cardBorder)
            Spacer()
            statItem(
                title: L10n.text("history.stat.totalCoffee", locale: locale),
                value: "\(Int(totalCoffeeGrams.rounded())) g"
            )
        }
        .cozyCard(cornerRadius: 18, padding: 16, hero: true)
    }

    private func statItem(title: String, value: String) -> some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(BrewTheme.secondaryText)
            Text(value)
                .font(.title3.weight(.bold).monospacedDigit())
                .foregroundStyle(BrewTheme.primaryText)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Method Filter Bar

    private var methodFilterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(
                    title: L10n.text("history.filter.all", locale: locale),
                    isSelected: selectedMethodFilter == nil
                ) {
                    selectedMethodFilter = nil
                }

                ForEach(BrewMethod.allCases) { method in
                    filterChip(
                        title: method.localizedName(in: locale),
                        isSelected: selectedMethodFilter == method
                    ) {
                        selectedMethodFilter = (selectedMethodFilter == method) ? nil : method
                    }
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func filterChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    isSelected ? BrewTheme.accent : BrewTheme.cardSurface,
                    in: Capsule()
                )
                .foregroundStyle(isSelected ? .white : BrewTheme.primaryText)
                .overlay(
                    Capsule()
                        .strokeBorder(isSelected ? Color.clear : BrewTheme.cardBorder, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - History Row

    private func historyRow(_ record: BrewRecord) -> some View {
        let trimmedBean = record.beanName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = record.tastingNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        let recipeLabel = record.displayRecipeName(in: locale)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: record.method.systemImage)
                    .font(.body)
                    .foregroundStyle(BrewTheme.accent)
                    .frame(width: 34, height: 34)
                    .background(BrewTheme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(record.primaryHeadline(in: locale))
                            .font(.headline)
                            .foregroundStyle(BrewTheme.primaryText)
                            .lineLimit(1)

                        if record.rating > 0 {
                            HStack(spacing: 2) {
                                Image(systemName: "star.fill")
                                    .font(.caption2)
                                Text("\(record.rating)")
                                    .font(.caption2.weight(.bold).monospacedDigit())
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(BrewTheme.honeyWarning.opacity(0.22), in: Capsule())
                            .foregroundStyle(BrewTheme.primaryText)
                        }
                    }

                    HStack(spacing: 4) {
                        if !trimmedBean.isEmpty {
                            Text(recipeLabel)
                            Text("•")
                        }
                        Text(formattedShortDate(record.brewedAt))
                    }
                    .font(.caption)
                    .foregroundStyle(BrewTheme.secondaryText)
                    .lineLimit(1)
                }

                Spacer()
            }

            HStack(spacing: 8) {
                metricBadge("\(formatWeight(record.doseGrams))g → \(String(format: "%.1f", record.actualWaterGrams))g")
                metricBadge(String(format: "1:%.1f", record.actualRatio))
                metricBadge(BrewCoordinator.formatTime(record.totalTimeSeconds))

                if record.usedSimulatedScale {
                    Text(L10n.text("history.simulatedBadge", locale: locale))
                        .font(.caption2.weight(.medium))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(BrewTheme.elevatedSurface, in: Capsule())
                        .foregroundStyle(BrewTheme.secondaryText)
                }
            }

            if !trimmedNotes.isEmpty {
                Text(trimmedNotes)
                    .font(.caption)
                    .foregroundStyle(BrewTheme.secondaryText)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 4)
    }

    private func metricBadge(_ text: String) -> some View {
        Text(text)
            .font(.caption2.weight(.semibold).monospacedDigit())
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(BrewTheme.elevatedSurface, in: Capsule())
            .foregroundStyle(BrewTheme.primaryText)
    }

    // MARK: - Empty State

    private var emptyHistoryView: some View {
        VStack(spacing: 16) {
            Image(systemName: "cup.and.saucer.fill")
                .font(.system(size: 44))
                .foregroundStyle(BrewTheme.accent)
                .frame(width: 84, height: 84)
                .background(BrewTheme.elevatedSurface, in: Circle())

            VStack(spacing: 6) {
                Text(L10n.text("history.empty.title", locale: locale))
                    .font(.title3.weight(.bold))
                    .foregroundStyle(BrewTheme.primaryText)

                Text(L10n.text("history.empty.subtitle", locale: locale))
                    .font(.subheadline)
                    .foregroundStyle(BrewTheme.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            HStack(spacing: 12) {
                Button {
                    onGoToBrew()
                } label: {
                    Label(L10n.text("history.empty.startBrewing", locale: locale), systemImage: "play.fill")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.borderedProminent)

                Button {
                    showingManualEntry = true
                } label: {
                    Label(L10n.text("history.logManual", locale: locale), systemImage: "plus")
                        .font(.subheadline.weight(.medium))
                }
                .buttonStyle(.bordered)
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    // MARK: - Actions & Formatting

    private func deleteRecords(at offsets: IndexSet) {
        for index in offsets {
            let record = filteredRecords[index]
            modelContext.delete(record)
        }
        try? modelContext.save()
    }

    private func formattedShortDate(_ date: Date) -> String {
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
