import SwiftUI

struct BrewView: View {
    @Bindable var coordinator: BrewCoordinator
    @Binding var showingScaleSheet: Bool
    @Binding var showingSettingsSheet: Bool
    let onOpenCalculator: () -> Void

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
                    stageTimelineCard
                }
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .safeAreaInset(edge: .bottom) {
                bottomControlBar
            }
            .navigationTitle("Pour Over")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingScaleSheet = true
                    } label: {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(coordinator.scaleService.isConnected ? Color.green : Color.orange)
                                .frame(width: 8, height: 8)
                            Text(coordinator.scaleService.connectedScaleName ?? "Connect Scale")
                                .font(.subheadline.weight(.medium))
                                .lineLimit(1)
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingSettingsSheet = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                }
            }
        }
    }

    // MARK: - Scale Status Bar

    private var scaleStatusBar: some View {
        HStack(spacing: 12) {
            if coordinator.scaleService.isConnected {
                Label(
                    coordinator.scaleService.transportMode == .simulated ? "Simulated Scale" : "Acaia Connected",
                    systemImage: coordinator.scaleService.transportMode == .simulated
                        ? "waveform.path.ecg"
                        : "dot.radiowaves.left.and.right"
                )
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

                Spacer()

                if let battery = coordinator.scaleService.batteryPercent {
                    Label("\(battery)%", systemImage: batterySymbol(for: battery))
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(battery < 20 ? .red : .secondary)
                }
            } else {
                Label("No scale connected", systemImage: "antenna.radiowaves.left.and.right.slash")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                Spacer()

                Button("Connect") {
                    showingScaleSheet = true
                }
                .font(.caption.weight(.semibold))
                .buttonStyle(.bordered)
                .controlSize(.mini)

                Button("Simulate") {
                    Task {
                        await coordinator.scaleService.connectSimulatedScale()
                    }
                }
                .font(.caption.weight(.semibold))
                .buttonStyle(.borderedProminent)
                .controlSize(.mini)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var ounceWarningBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            Text("Scale is reporting ounces — readings are automatically converted to grams.")
                .font(.caption)
                .foregroundStyle(.primary)
            Spacer()
        }
        .padding(12)
        .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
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
                .foregroundStyle(Color("AccentColor"))
                .frame(width: 38, height: 38)
                .background(Color("AccentColor").opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(recipe.name)
                    .font(.headline)
                Text("\(formatDose(dose))g coffee  •  \(water)g water  •  1:\(String(format: "%.1f", ratio))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("Scale", action: onOpenCalculator)
                .font(.caption.weight(.semibold))
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(coordinator.phase == .brewing || coordinator.phase == .armed)
        }
        .padding(14)
        .background(.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: - Live Telemetry Card

    private var telemetryHeroCard: some View {
        let targetWater = Int(coordinator.totalTargetWaterGrams.rounded())

        return VStack(spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("WEIGHT")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                    HStack(alignment: .lastTextBaseline, spacing: 4) {
                        Text(String(format: "%.1f", coordinator.currentWeightGrams))
                            .font(.system(size: 52, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                        Text("g")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("TARGET")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                    Text("\(targetWater) g")
                        .font(.title2.weight(.bold).monospacedDigit())
                        .foregroundStyle(Color("AccentColor"))
                }
            }

            ProgressView(value: coordinator.overallWaterProgress)
                .tint(Color("AccentColor"))
                .scaleEffect(x: 1, y: 1.8, anchor: .center)

            Divider()

            HStack {
                telemetryMetric(
                    title: "TIMER",
                    value: coordinator.formattedElapsedTime,
                    unit: nil
                )
                Spacer()
                Divider().frame(height: 30)
                Spacer()
                telemetryMetric(
                    title: "FLOW RATE",
                    value: String(format: "%.1f", coordinator.flowRateGramsPerSecond),
                    unit: "g/s"
                )
                Spacer()
                Divider().frame(height: 30)
                Spacer()
                telemetryMetric(
                    title: "STAGE",
                    value: stageCounterText,
                    unit: nil
                )
            }
        }
        .padding(18)
        .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func telemetryMetric(title: String, value: String, unit: String?) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(value)
                    .font(.title3.weight(.semibold).monospacedDigit())
                if let unit {
                    Text(unit)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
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
                        .foregroundStyle(.primary)
                    Text(style.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }

            if coordinator.phase == .brewing, let stage = coordinator.activeStage, !stage.stage.note.isEmpty {
                Text(stage.stage.note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)
            }

            if coordinator.phase == .armed {
                HStack {
                    ProgressView()
                        .controlSize(.small)
                    Text("Listening for pour on scale…")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Start Now") {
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
        .background(style.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(style.tint.opacity(0.35), lineWidth: 1)
        )
    }

    // MARK: - Stage Timeline

    private var stageTimelineCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Pour Timeline")
                    .font(.headline)
                Spacer()
                Text("Total \(BrewCoordinator.formatTime(coordinator.engine.totalRecipeDurationSeconds))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            ForEach(coordinator.scaledStages) { stage in
                stageRow(stage)
            }
        }
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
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
                    .fill(isCompleted ? Color.green : (isActive ? Color("AccentColor") : Color(.tertiarySystemFill)))
                    .frame(width: 28, height: 28)

                if isCompleted {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                } else {
                    Image(systemName: stage.stage.kind.systemImage)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(isActive ? .white : .secondary)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(stage.stage.name)
                    .font(.subheadline.weight(isActive ? .bold : .medium))
                    .foregroundStyle(isActive ? .primary : (isCompleted ? .secondary : .primary))
                Text("\(BrewCoordinator.formatTime(stage.startTimeSeconds)) – \(BrewCoordinator.formatTime(stage.endTimeSeconds))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if stage.stage.kind.addsWater {
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(Int(stage.cumulativeTargetGrams.rounded())) g")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(isActive ? Color("AccentColor") : .primary)
                    Text("+\(Int(stage.stageWaterGrams.rounded())) g")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            } else {
                Text(stage.stage.kind.rawValue)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(
            isActive
                ? Color("AccentColor").opacity(0.10)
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
                    Label("Auto-Tare & Auto-Start on First Pour", systemImage: "wand.and.stars")
                        .font(.caption.weight(.medium))
                }
                .toggleStyle(.switch)
                .controlSize(.small)
                .onChange(of: settings.autoStartEnabled) { _, _ in
                    coordinator.syncRecipeAndSettings()
                }
            }

            HStack(spacing: 12) {
                Button {
                    Task { await coordinator.tareScale() }
                } label: {
                    Label("Tare", systemImage: "0.circle")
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
        .background(.ultraThinMaterial)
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
                        ? "Arm Brew"
                        : "Start Brew",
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
                Label("Cancel", systemImage: "xmark")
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
                    Label("Pause", systemImage: "pause.fill")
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
                .accessibilityLabel("Finish Brew")
            }

        case .paused:
            HStack(spacing: 8) {
                Button {
                    Task { await coordinator.resumeBrew() }
                } label: {
                    Label("Resume", systemImage: "play.fill")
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
                .accessibilityLabel("Reset Brew")
            }

        case .completed:
            Button {
                Task { await coordinator.resetBrew() }
            } label: {
                Label("New Brew", systemImage: "arrow.counterclockwise")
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
        switch guidance {
        case .readyToStart:
            return GuidanceStyle(
                icon: "sparkles",
                headline: "Ready to Brew",
                detail: "Place dripper & ground coffee on your Acaia Pearl, then tap Arm Brew.",
                tint: Color("AccentColor")
            )
        case .waitingForFirstPour(let threshold):
            return GuidanceStyle(
                icon: "drop.circle",
                headline: "Auto-Tared — Start Pouring",
                detail: "Timer starts automatically once \(String(format: "%.1f", threshold)) g of water hits the bed.",
                tint: .blue
            )
        case .pourToTarget(let stageName, let remaining, let target):
            return GuidanceStyle(
                icon: "drop.fill",
                headline: "\(stageName) — Pour to \(Int(target.rounded())) g",
                detail: "\(Int(remaining.rounded())) g remaining in this stage.",
                tint: Color("AccentColor")
            )
        case .slowDownNearTarget(let stageName, let remaining, let target):
            return GuidanceStyle(
                icon: "tortoise.fill",
                headline: "Slow Down — Almost at \(Int(target.rounded())) g",
                detail: "Only \(String(format: "%.1f", max(0, remaining))) g left for \(stageName).",
                tint: .yellow
            )
        case .holdUntilNextStage(let stageName, let nextName, let seconds):
            let nextText = nextName.map { "Next: \($0) in \(BrewCoordinator.formatTime(seconds))" }
                ?? "Hold for \(BrewCoordinator.formatTime(seconds))"
            return GuidanceStyle(
                icon: "checkmark.circle.fill",
                headline: "\(stageName) Target Reached",
                detail: nextText,
                tint: .green
            )
        case .drawdown(let seconds):
            return GuidanceStyle(
                icon: "hourglass",
                headline: "Drawdown",
                detail: "Let coffee drain cleanly — \(BrewCoordinator.formatTime(seconds)) remaining.",
                tint: .indigo
            )
        case .paused:
            return GuidanceStyle(
                icon: "pause.circle.fill",
                headline: "Brew Paused",
                detail: "Tap Resume when ready, or Reset to start fresh.",
                tint: .secondary
            )
        case .finished(let finalWeight, let totalTime):
            return GuidanceStyle(
                icon: "cup.and.saucer.fill",
                headline: "Brew Complete",
                detail: "\(String(format: "%.1f", finalWeight)) g in \(BrewCoordinator.formatTime(totalTime)). Enjoy!",
                tint: .green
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
