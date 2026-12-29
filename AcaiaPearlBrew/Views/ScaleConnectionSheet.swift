import AcaiaSDK
import SwiftUI

struct ScaleConnectionSheet: View {
    @Bindable var scaleService: ScaleService
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    var body: some View {
        NavigationStack {
            List {
                modeSection

                if let error = scaleService.errorMessage {
                    Section {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(BrewTheme.honeyWarning)
                            Text(error)
                                .font(.subheadline)
                                .foregroundStyle(BrewTheme.primaryText)
                        }
                    }
                    .listRowBackground(BrewTheme.cardSurface)
                }

                if scaleService.isConnected {
                    connectedScaleSection
                }

                scanSection
            }
            .scrollContentBackground(.hidden)
            .background(BrewTheme.canvasBackground)
            .navigationTitle(L10n.text("nav.scale", locale: locale))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text("common.done", locale: locale)) { dismiss() }
                }
            }
            .onAppear {
                if !scaleService.isConnected {
                    scaleService.startScan()
                }
            }
            .onDisappear {
                scaleService.stopScan()
            }
        }
    }

    // MARK: - Sections

    private var modeSection: some View {
        Section {
            Picker(L10n.text("scale.section.transport", locale: locale), selection: Binding(
                get: { scaleService.transportMode },
                set: { newMode in
                    Task {
                        await scaleService.setTransportMode(newMode)
                        scaleService.startScan()
                    }
                }
            )) {
                ForEach(ScaleTransportMode.allCases) { mode in
                    Text(mode.localizedName(in: locale)).tag(mode)
                }
            }
            .pickerStyle(.segmented)
        } header: {
            Text(L10n.text("scale.section.transport", locale: locale))
        } footer: {
            if scaleService.transportMode == .simulated {
                Text(L10n.text("scale.footer.simulated", locale: locale))
            } else {
                Text(L10n.text("scale.footer.bluetooth", locale: locale))
            }
        }
        .listRowBackground(BrewTheme.cardSurface)
    }

    private var connectedScaleSection: some View {
        Section(L10n.text("scale.section.connected", locale: locale)) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(scaleService.connectedScaleName ?? L10n.text("nav.scale", locale: locale))
                        .font(.headline)
                        .foregroundStyle(BrewTheme.primaryText)
                    HStack(spacing: 12) {
                        Text("\(scaleService.formattedWeightGrams) g")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(BrewTheme.secondaryText)
                        if let battery = scaleService.batteryPercent {
                            Label("\(battery)%", systemImage: "battery.75percent")
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(BrewTheme.secondaryText)
                        }
                    }
                }
                Spacer()
                Button(L10n.text("scale.disconnect", locale: locale), role: .destructive) {
                    Task { await scaleService.disconnect() }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            HStack(spacing: 10) {
                Button(L10n.text("brew.tare", locale: locale)) {
                    Task { await scaleService.tare() }
                }
                .buttonStyle(.bordered)

                if scaleService.hasScaleTimer {
                    Button(L10n.text("scale.startTimer", locale: locale)) {
                        Task { await scaleService.resetAndStartTimer() }
                    }
                    .buttonStyle(.bordered)

                    Button(L10n.text("scale.stop", locale: locale)) {
                        Task { await scaleService.stopTimer() }
                    }
                    .buttonStyle(.bordered)
                }
            }
            .controlSize(.small)
        }
        .listRowBackground(BrewTheme.cardSurface)
    }

    private var scanSection: some View {
        Section {
            if scaleService.discoveredScales.isEmpty {
                HStack(spacing: 10) {
                    if scaleService.isScanning {
                        ProgressView()
                            .tint(BrewTheme.accent)
                        Text(L10n.text("scale.searching", locale: locale))
                            .foregroundStyle(BrewTheme.secondaryText)
                    } else {
                        Text(L10n.text("scale.noneFound", locale: locale))
                            .foregroundStyle(BrewTheme.secondaryText)
                    }
                }
                .padding(.vertical, 6)
            } else {
                ForEach(scaleService.discoveredScales) { discovered in
                    Button {
                        Task {
                            await scaleService.connect(to: discovered)
                            if scaleService.isConnected {
                                dismiss()
                            }
                        }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(discovered.name)
                                    .font(.headline)
                                    .foregroundStyle(BrewTheme.primaryText)
                                Text(
                                    discovered.hasTimer
                                        ? L10n.text("scale.supportsTimer", locale: locale)
                                        : L10n.text("scale.supportsWeightOnly", locale: locale)
                                )
                                .font(.caption)
                                .foregroundStyle(BrewTheme.secondaryText)
                            }
                            Spacer()
                            if scaleService.connectingScaleID == discovered.id {
                                ProgressView()
                                    .tint(BrewTheme.accent)
                            } else if scaleService.connectedScaleID == discovered.id {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(BrewTheme.sage)
                            } else if let rssi = discovered.rssi {
                                Text("\(rssi) dBm")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(BrewTheme.secondaryText)
                            }
                        }
                    }
                    .disabled(scaleService.connectingScaleID != nil)
                }
            }
        } header: {
            HStack {
                Text(L10n.text("scale.section.nearby", locale: locale))
                Spacer()
                Button(scaleService.isScanning ? L10n.text("scale.stop", locale: locale) : L10n.text("scale.scan", locale: locale)) {
                    if scaleService.isScanning {
                        scaleService.stopScan()
                    } else {
                        scaleService.startScan()
                    }
                }
                .font(.caption.weight(.semibold))
            }
        }
        .listRowBackground(BrewTheme.cardSurface)
    }
}
