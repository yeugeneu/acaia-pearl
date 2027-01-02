import SwiftData
import SwiftUI

struct BrewView: View {
    @Bindable var coordinator: BrewCoordinator
    @Binding var showingScaleSheet: Bool
    @Binding var showingSettingsSheet: Bool
    let onOpenCalculator: () -> Void
    let onOpenHistory: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.modelContext) private var modelContext
    @State private var editingSavedRecord: BrewRecord?

    /// True whenever the current pour stage (or total brew) has reached its target water weight.
    private var isTargetWeightReached: Bool {
        guard coordinator.settings.targetGreenFeedbackEnabled else { return false }
        switch coordinator.guidance {
        case .holdUntilNextStage, .finished:
            return true
        case .drawdown:
            let tolerance = coordinator.engine.config.targetReachedToleranceGrams
            return coordinator.totalTargetWaterGrams > 0
                && coordinator.currentWeightGrams >= (coordinator.totalTargetWaterGrams - tolerance)
        default:
            return false
        }
    }

    private var isApproachingTarget: Bool {
        if case .slowDownNearTarget = coordinator.guidance {
            return true
        }
        return false
    }

    private var activeCanvasBackground: Color {
        isTargetWeightReached ? BrewTheme.targetReachedCanvas : BrewTheme.canvasBackground
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    scaleStatusBar
                    if coordinator.scaleService.isOunceMode {
                        ounceWarningBanner
                    }
                    recipeSummaryCard
                    telemetryHeroCard
                    guidanceBannerCard
                    if coordinator.phase == .completed,
                       let savedRecord = coordinator.latestSavedRecord,
                       savedRecord.modelContext != nil,
                       !savedRecord.isDeleted {
                        savedBrewLogCard(savedRecord)
                    }
                    stageTimelineCard
                }
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(activeCanvasBackground.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) {
                bottomControlBar
            }
            .animation(.easeInOut(duration: 0.45), value: isTargetWeightReached)
            .animation(.easeInOut(duration: 0.25), value: isApproachingTarget)
            .navigationTitle(L10n.text("nav.pourOver", locale: locale))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(activeCanvasBackground, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingScaleSheet = true
                    } label: {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(coordinator.scaleService.isConnected ? BrewTheme.sage : BrewTheme.cremaGold)
                                .frame(width: 8, height: 8)
                            Text(coordinator.scaleService.connectedScaleName ?? L10n.text("brew.connectScale", locale: locale))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(BrewTheme.primaryText)
                                .lineLimit(1)
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingSettingsSheet = true
                    } label: {
                        Image(systemName: "gearshape")
                            .foregroundStyle(BrewTheme.primaryText)
                    }
                    .accessibilityLabel(L10n.text("nav.settings", locale: locale))
                }
            }
            .sheet(item: $editingSavedRecord) { record in
                BrewRecordEditorSheet(record: record, recipeStore: coordinator.recipeStore)
                    .tint(BrewTheme.accent)
                    .preferredColorScheme(.light)
                    .environment(\.locale, locale)
            }
        }
    }

    // MARK: - Scale Status Bar

    private var scaleStatusBar: some View {
        HStack(spacing: 12) {
            if coordinator.scaleService.isConnected {
                Label(
                    coordinator.scaleService.transportMode == .simulated
                        ? L10n.text("brew.simulatedScale", locale: locale)
                        : L10n.text("brew.acaiaConnected", locale: locale),
                    systemImage: coordinator.scaleService.transportMode == .simulated
                        ? "waveform.path.ecg"
                        : "dot.radiowaves.left.and.right"
                )
                .font(.caption.weight(.semibold))
                .foregroundStyle(BrewTheme.secondaryText)

                Spacer()

                if let battery = coordinator.scaleService.batteryPercent {
                    Label("\(battery)%", systemImage: batterySymbol(for: battery))
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(battery < 20 ? BrewTheme.terracotta : BrewTheme.secondaryText)
                }
            } else {
                Label(L10n.text("brew.noScaleConnected", locale: locale), systemImage: "antenna.radiowaves.left.and.right.slash")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(BrewTheme.secondaryText)

                Spacer()

                Button(L10n.text("brew.connect", locale: locale)) {
                    showingScaleSheet = true
                }
                .font(.caption.weight(.semibold))
                .buttonStyle(.bordered)
                .controlSize(.mini)

                Button(L10n.text("brew.simulate", locale: locale)) {
                    Task {
                        await coordinator.scaleService.connectSimulatedScale()
                    }
                }
                .font(.caption.weight(.semibold))
                .buttonStyle(.borderedProminent)
                .controlSize(.mini)
            }
        }
        .cozyCard(cornerRadius: 14, padding: 12)
    }

    private var ounceWarningBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(BrewTheme.honeyWarning)
            Text(L10n.text("brew.ounceWarning", locale: locale))
                .font(.caption)
                .foregroundStyle(BrewTheme.primaryText)
            Spacer()
        }
        .padding(12)
        .background(BrewTheme.honeyWarning.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(BrewTheme.honeyWarning.opacity(0.35), lineWidth: 1)
        )
    }

    // MARK: - Recipe Summary Card

    private var recipeSummaryCard: some View {
        let recipe = coordinator.recipeStore.selectedRecipe
        let dose = coordinator.recipeStore.activeDoseGrams
        let ratio = coordinator.recipeStore.activeRatio
        let water = Int(coordinator.recipeStore.activeTargetWaterGrams.rounded())

        return HStack(spacing: 12) {
            Image(systemName: recipe.method.systemImage)
                .font(.title3)
                .foregroundStyle(BrewTheme.accent)
                .frame(width: 40, height: 40)
                .background(BrewTheme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(recipe.displayName(in: locale))
                    .font(.headline)
                    .foregroundStyle(BrewTheme.primaryText)
                Text(
                    L10n.format(
                        "brew.recipeSummaryFormat",
                        locale: locale,
                        formatDose(dose),
                        water,
                        String(format: "%.1f", ratio)
                    )
                )
                .font(.caption.monospacedDigit())
                .foregroundStyle(BrewTheme.secondaryText)
            }

            Spacer()

            Button(L10n.text("brew.scaleAction", locale: locale), action: onOpenCalculator)
                .font(.caption.weight(.semibold))
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(coordinator.phase == .brewing || coordinator.phase == .armed)
        }
        .cozyCard(cornerRadius: 16, padding: 14)
    }

    // MARK: - Live Telemetry Card

    private var telemetryHeroCard: some View {
        let targetWater = Int(coordinator.totalTargetWaterGrams.rounded())
        let accentColor = isTargetWeightReached ? BrewTheme.targetReachedAccent : BrewTheme.accent
        let borderColor: Color = isTargetWeightReached
            ? BrewTheme.targetReachedAccent.opacity(0.65)
            : (isApproachingTarget ? BrewTheme.honeyWarning : BrewTheme.cardBorder)
        let borderWidth: CGFloat = (isTargetWeightReached || isApproachingTarget) ? 2 : 1

        return VStack(spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.text("brew.metric.weight", locale: locale))
                        .font(.caption2.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(BrewTheme.secondaryText)
                    HStack(alignment: .lastTextBaseline, spacing: 4) {
                        Text(String(format: "%.1f", coordinator.currentWeightGrams))
                            .font(.system(size: 54, weight: .bold, design: .rounded))
                            .foregroundStyle(isTargetWeightReached ? BrewTheme.targetReachedAccent : BrewTheme.primaryText)
                            .monospacedDigit()
                            .contentTransition(.numericText())
                        Text("g")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(BrewTheme.secondaryText)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 6) {
                    if isTargetWeightReached {
                        Label(L10n.text("brew.targetReachedBadge", locale: locale), systemImage: "checkmark.circle.fill")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(BrewTheme.targetReachedAccent.opacity(0.16), in: Capsule())
                            .foregroundStyle(BrewTheme.targetReachedAccent)
                            .transition(.scale.combined(with: .opacity))
                    } else {
                        Text(L10n.text("brew.metric.target", locale: locale))
                            .font(.caption2.weight(.bold))
                            .tracking(0.8)
                            .foregroundStyle(BrewTheme.secondaryText)
                    }
                    Text("\(targetWater) g")
                        .font(.title2.weight(.bold).monospacedDigit())
                        .foregroundStyle(accentColor)
                }
            }

            ProgressView(value: coordinator.overallWaterProgress)
                .tint(accentColor)
                .scaleEffect(x: 1, y: 1.8, anchor: .center)

            Divider()
                .overlay(isTargetWeightReached ? BrewTheme.targetReachedBorder : BrewTheme.cardBorder)

            HStack {
                telemetryMetric(
                    title: L10n.text("brew.metric.timer", locale: locale),
                    value: coordinator.formattedElapsedTime,
                    unit: nil
                )
                Spacer()
                Divider().frame(height: 30).overlay(BrewTheme.cardBorder)
                Spacer()
                telemetryMetric(
                    title: L10n.text("brew.metric.flowRate", locale: locale),
                    value: String(format: "%.1f", coordinator.flowRateGramsPerSecond),
                    unit: "g/s"
                )
                Spacer()
                Divider().frame(height: 30).overlay(BrewTheme.cardBorder)
                Spacer()
                telemetryMetric(
                    title: L10n.text("brew.metric.stage", locale: locale),
                    value: stageCounterText,
                    unit: nil
                )
            }
        }
        .padding(20)
        .background {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    isTargetWeightReached
                        ? AnyShapeStyle(BrewTheme.targetReachedHeroGradient)
                        : AnyShapeStyle(BrewTheme.heroGradient)
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(borderColor, lineWidth: borderWidth)
        }
        .shadow(color: BrewTheme.cardShadow, radius: 10, x: 0, y: 4)
    }

    private func telemetryMetric(title: String, value: String, unit: String?) -> some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.caption2.weight(.bold))
                .tracking(0.6)
                .foregroundStyle(BrewTheme.secondaryText)
            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(value)
                    .font(.title3.weight(.semibold).monospacedDigit())
                    .foregroundStyle(BrewTheme.primaryText)
                if let unit {
                    Text(unit)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(BrewTheme.secondaryText)
                }
            }
        }
    }

    private var stageCounterText: String {
        guard !coordinator.scaledStages.isEmpty else { return "—" }
        let current = (coordinator.activeStage?.index ?? 0) + 1
        return "\(current)/\(coordinator.scaledStages.count)"
    }

    // MARK: - Live Guided Banner

    private var guidanceBannerCard: some View {
        let style = guidancePresentation(for: coordinator.guidance)

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: style.icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(style.tint)

                VStack(alignment: .leading, spacing: 2) {
                    Text(style.headline)
                        .font(.headline)
                        .foregroundStyle(BrewTheme.primaryText)
                    Text(style.detail)
                        .font(.subheadline)
                        .foregroundStyle(BrewTheme.secondaryText)
                }

                Spacer()
            }

            if coordinator.phase == .brewing, let stage = coordinator.activeStage {
                let note = stage.stage.displayNote(in: locale)
                if !note.isEmpty {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(BrewTheme.secondaryText)
                        .padding(.top, 2)
                }
            }

            if coordinator.phase == .armed {
                HStack {
                    ProgressView()
                        .controlSize(.small)
                        .tint(BrewTheme.terracotta)
                    Text(L10n.text("brew.listeningForPour", locale: locale))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(BrewTheme.secondaryText)
                    Spacer()
                    Button(L10n.text("brew.startNow", locale: locale)) {
                        Task { await coordinator.startBrewImmediately() }
                    }
                    .font(.caption.weight(.semibold))
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(style.tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(style.tint.opacity(0.35), lineWidth: 1)
        )
    }

    // MARK: - Saved Brew Log Card

    private func savedBrewLogCard(_ record: BrewRecord) -> some View {
        let trimmedBean = record.beanName.trimmingCharacters(in: .whitespacesAndNewlines)

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(BrewTheme.targetReachedAccent)

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.text("brew.savedToHistoryTitle", locale: locale))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(BrewTheme.primaryText)
                    Text(
                        trimmedBean.isEmpty
                            ? L10n.text("brew.savedToHistorySubtitle", locale: locale)
                            : trimmedBean
                    )
                    .font(.caption)
                    .foregroundStyle(BrewTheme.secondaryText)
                    .lineLimit(1)
                }

                Spacer()

                StarRatingPicker(
                    rating: Binding(
                        get: { record.rating },
                        set: { newValue in
                            record.rating = newValue
                            try? modelContext.save()
                        }
                    ),
                    starSize: 16
                )
            }

            HStack(spacing: 10) {
                Button {
                    editingSavedRecord = record
                } label: {
                    Label(L10n.text("brew.addTastingNotes", locale: locale), systemImage: "square.and.pencil")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Button {
                    onOpenHistory()
                } label: {
                    Label(L10n.text("brew.viewHistory", locale: locale), systemImage: "clock.arrow.circlepath")
                        .font(.caption.weight(.medium))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .cozyCard(cornerRadius: 18, padding: 14)
    }

    // MARK: - Stage Timeline

    private var stageTimelineCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(L10n.text("brew.pourTimeline", locale: locale))
                    .font(.headline)
                    .foregroundStyle(BrewTheme.primaryText)
                Spacer()
                Text(
                    L10n.format(
                        "brew.totalTimeFormat",
                        locale: locale,
                        BrewCoordinator.formatTime(coordinator.engine.totalRecipeDurationSeconds)
                    )
                )
                .font(.caption.monospacedDigit())
                .foregroundStyle(BrewTheme.secondaryText)
            }

            ForEach(coordinator.scaledStages) { stage in
                stageRow(stage)
            }
        }
        .cozyCard(cornerRadius: 18, padding: 16)
    }

    private func stageRow(_ stage: ScaledPourStage) -> some View {
        let activeIndex = coordinator.activeStage?.index ?? -1
        let isCompleted: Bool = {
            if coordinator.phase == .completed { return true }
            if coordinator.phase == .brewing || coordinator.phase == .paused {
                return stage.index < activeIndex
            }
            return false
        }()
        let isActive = (coordinator.phase == .brewing || coordinator.phase == .paused) && stage.index == activeIndex

        return HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(isCompleted ? BrewTheme.sage : (isActive ? BrewTheme.accent : BrewTheme.elevatedSurface))
                    .frame(width: 28, height: 28)

                if isCompleted {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                } else {
                    Image(systemName: stage.stage.kind.systemImage)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(isActive ? .white : BrewTheme.secondaryText)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(stage.stage.displayName(in: locale))
                    .font(.subheadline.weight(isActive ? .bold : .medium))
                    .foregroundStyle(isActive ? BrewTheme.primaryText : (isCompleted ? BrewTheme.secondaryText : BrewTheme.primaryText))
                Text("\(BrewCoordinator.formatTime(stage.startTimeSeconds)) – \(BrewCoordinator.formatTime(stage.endTimeSeconds))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(BrewTheme.secondaryText)
            }

            Spacer()

            if stage.stage.kind.addsWater {
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(Int(stage.cumulativeTargetGrams.rounded())) g")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(isActive ? BrewTheme.accent : BrewTheme.primaryText)
                    Text("+\(Int(stage.stageWaterGrams.rounded())) g")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(BrewTheme.secondaryText)
                }
            } else {
                Text(stage.stage.kind.localizedName(in: locale))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(BrewTheme.secondaryText)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(
            isActive
                ? BrewTheme.accent.opacity(0.11)
                : Color.clear,
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
    }

    // MARK: - Bottom Control Bar

    private var bottomControlBar: some View {
        @Bindable var settings = coordinator.settings

        return VStack(spacing: 10) {
            if coordinator.phase == .idle || coordinator.phase == .completed {
                Toggle(isOn: $settings.autoStartEnabled) {
                    Label(L10n.text("brew.autoStartToggle", locale: locale), systemImage: "wand.and.stars")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(BrewTheme.primaryText)
                }
                .toggleStyle(.switch)
                .tint(BrewTheme.accent)
                .controlSize(.small)
                .onChange(of: settings.autoStartEnabled) { _, _ in
                    coordinator.syncRecipeAndSettings()
                }
            }

            HStack(spacing: 12) {
                Button {
                    Task { await coordinator.tareScale() }
                } label: {
                    Label(L10n.text("brew.tare", locale: locale), systemImage: "0.circle")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.bordered)
                .disabled(!coordinator.scaleService.isConnected)

                primaryActionButton
            }
        }
        .padding(.horizontal)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .background((isTargetWeightReached ? BrewTheme.targetReachedCard : BrewTheme.cardSurface).opacity(0.95))
        .overlay(alignment: .top) {
            Rectangle()
                .fill(isTargetWeightReached ? BrewTheme.targetReachedBorder : BrewTheme.cardBorder)
                .frame(height: 1)
        }
    }

    @ViewBuilder
    private var primaryActionButton: some View {
        switch coordinator.phase {
        case .idle:
            Button {
                Task { await coordinator.startGuidedBrew() }
            } label: {
                Label(
                    coordinator.settings.autoStartEnabled && coordinator.scaleService.isConnected
                        ? L10n.text("brew.armBrew", locale: locale)
                        : L10n.text("brew.startBrew", locale: locale),
                    systemImage: "play.fill"
                )
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)

        case .armed:
            Button(role: .destructive) {
                Task { await coordinator.resetBrew() }
            } label: {
                Label(L10n.text("common.cancel", locale: locale), systemImage: "xmark")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)

        case .brewing:
            HStack(spacing: 8) {
                Button {
                    Task { await coordinator.pauseBrew() }
                } label: {
                    Label(L10n.text("brew.pause", locale: locale), systemImage: "pause.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)

                Button {
                    Task { await coordinator.finishBrewNow() }
                } label: {
                    Image(systemName: "flag.checkered")
                        .font(.headline)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 14)
                }
                .buttonStyle(.bordered)
                .accessibilityLabel(L10n.text("brew.finishBrew", locale: locale))
            }

        case .paused:
            HStack(spacing: 8) {
                Button {
                    Task { await coordinator.resumeBrew() }
                } label: {
                    Label(L10n.text("brew.resume", locale: locale), systemImage: "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)

                Button(role: .destructive) {
                    Task { await coordinator.resetBrew() }
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.headline)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 14)
                }
                .buttonStyle(.bordered)
                .accessibilityLabel(L10n.text("brew.resetBrew", locale: locale))
            }

        case .completed:
            Button {
                Task { await coordinator.resetBrew() }
            } label: {
                Label(L10n.text("brew.newBrew", locale: locale), systemImage: "arrow.counterclockwise")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Presentation Helpers

    private struct GuidanceStyle {
        let icon: String
        let headline: String
        let detail: String
        let tint: Color
    }

    private func guidancePresentation(for guidance: PourGuidance) -> GuidanceStyle {
        let localizedStageName = coordinator.activeStage?.stage.displayName(in: locale)
        let localizedNextStageName = coordinator.nextStage?.stage.displayName(in: locale)

        switch guidance {
        case .readyToStart:
            return GuidanceStyle(
                icon: "sparkles",
                headline: L10n.text("guidance.ready.headline", locale: locale),
                detail: L10n.text("guidance.ready.detail", locale: locale),
                tint: BrewTheme.accent
            )
        case .waitingForFirstPour(let threshold):
            return GuidanceStyle(
                icon: "drop.circle",
                headline: L10n.text("guidance.waiting.headline", locale: locale),
                detail: L10n.format("guidance.waiting.detailFormat", locale: locale, String(format: "%.1f", threshold)),
                tint: BrewTheme.terracotta
            )
        case .pourToTarget(let stageName, let remaining, let target):
            let displayName = localizedStageName ?? stageName
            return GuidanceStyle(
                icon: "drop.fill",
                headline: L10n.format("guidance.pour.headlineFormat", locale: locale, displayName, Int(target.rounded())),
                detail: L10n.format("guidance.pour.detailFormat", locale: locale, Int(remaining.rounded())),
                tint: BrewTheme.accent
            )
        case .slowDownNearTarget(let stageName, let remaining, let target):
            let displayName = localizedStageName ?? stageName
            return GuidanceStyle(
                icon: "tortoise.fill",
                headline: L10n.format("guidance.slowDown.headlineFormat", locale: locale, Int(target.rounded())),
                detail: L10n.format(
                    "guidance.slowDown.detailFormat",
                    locale: locale,
                    String(format: "%.1f", max(0, remaining)),
                    displayName
                ),
                tint: BrewTheme.honeyWarning
            )
        case .holdUntilNextStage(let stageName, let nextName, let seconds):
            let displayName = localizedStageName ?? stageName
            let displayNext = localizedNextStageName ?? nextName
            let timeText = BrewCoordinator.formatTime(seconds)
            let detail = displayNext.map {
                L10n.format("guidance.hold.nextFormat", locale: locale, $0, timeText)
            } ?? L10n.format("guidance.hold.waitFormat", locale: locale, timeText)
            return GuidanceStyle(
                icon: "checkmark.circle.fill",
                headline: L10n.format("guidance.hold.headlineFormat", locale: locale, displayName),
                detail: detail,
                tint: BrewTheme.targetReachedAccent
            )
        case .drawdown(let seconds):
            return GuidanceStyle(
                icon: "hourglass",
                headline: L10n.text("guidance.drawdown.headline", locale: locale),
                detail: L10n.format("guidance.drawdown.detailFormat", locale: locale, BrewCoordinator.formatTime(seconds)),
                tint: isTargetWeightReached ? BrewTheme.targetReachedAccent : BrewTheme.spicedPlum
            )
        case .paused:
            return GuidanceStyle(
                icon: "pause.circle.fill",
                headline: L10n.text("guidance.paused.headline", locale: locale),
                detail: L10n.text("guidance.paused.detail", locale: locale),
                tint: BrewTheme.secondaryText
            )
        case .finished(let finalWeight, let totalTime):
            return GuidanceStyle(
                icon: "cup.and.saucer.fill",
                headline: L10n.text("guidance.finished.headline", locale: locale),
                detail: L10n.format(
                    "guidance.finished.detailFormat",
                    locale: locale,
                    String(format: "%.1f", finalWeight),
                    BrewCoordinator.formatTime(totalTime)
                ),
                tint: BrewTheme.targetReachedAccent
            )
        }
    }

    private func batterySymbol(for percent: Int) -> String {
        switch percent {
        case 75...100: return "battery.100percent"
        case 50..<75: return "battery.75percent"
        case 25..<50: return "battery.50percent"
        default: return "battery.25percent"
        }
    }

    private func formatDose(_ dose: Double) -> String {
        dose.truncatingRemainder(dividingBy: 1) == 0
            ? String(format: "%.0f", dose)
            : String(format: "%.1f", dose)
    }
}
