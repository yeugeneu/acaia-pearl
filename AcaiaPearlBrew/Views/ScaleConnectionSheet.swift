import AcaiaSDK
import SwiftUI

struct ScaleConnectionSheet: View {
    @Bindable var scaleService: ScaleService
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                modeSection

                if let error = scaleService.errorMessage {
                    Section {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            Text(error)
                                .font(.subheadline)
                        }
                    }
                }

                if scaleService.isConnected {
                    connectedScaleSection
                }

                scanSection
            }
            .navigationTitle("Acaia Scale")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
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
            Picker("Connection Mode", selection: Binding(
                get: { scaleService.transportMode },
                set: { newMode in
                    Task {
                        await scaleService.setTransportMode(newMode)
                        scaleService.startScan()
                    }
                }
            )) {
                ForEach(ScaleTransportMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
        } header: {
            Text("Transport")
        } footer: {
            if scaleService.transportMode == .simulated {
                Text("Uses AcaiaSDK's built-in simulated scale so you can test scanning, weight streaming, tare, and guided brews in Xcode Simulator without hardware.")
            } else {
                Text("Scans via Core Bluetooth for Acaia Pearl, Pearl S, Lunar, Pyxis, Onyx, Cinco, Cosmo, and Umbra scales.")
            }
        }
    }

    private var connectedScaleSection: some View {
        Section("Connected") {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(scaleService.connectedScaleName ?? "Acaia Scale")
                        .font(.headline)
                    HStack(spacing: 12) {
                        Text("\(scaleService.formattedWeightGrams) g")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                        if let battery = scaleService.batteryPercent {
                            Label("\(battery)%", systemImage: "battery.75percent")
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                Spacer()
                Button("Disconnect", role: .destructive) {
                    Task { await scaleService.disconnect() }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            HStack(spacing: 10) {
                Button("Tare") {
                    Task { await scaleService.tare() }
                }
                .buttonStyle(.bordered)

                if scaleService.hasScaleTimer {
                    Button("Start Timer") {
                        Task { await scaleService.resetAndStartTimer() }
                    }
                    .buttonStyle(.bordered)

                    Button("Stop") {
                        Task { await scaleService.stopTimer() }
                    }
                    .buttonStyle(.bordered)
                }
            }
            .controlSize(.small)
        }
    }

    private var scanSection: some View {
        Section {
            if scaleService.discoveredScales.isEmpty {
                HStack(spacing: 10) {
                    if scaleService.isScanning {
                        ProgressView()
                        Text("Searching for Acaia scales…")
                            .foregroundStyle(.secondary)
                    } else {
                        Text("No scales found yet. Wake your Acaia Pearl and tap Scan.")
                            .foregroundStyle(.secondary)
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
                                    .foregroundStyle(.primary)
                                Text(discovered.hasTimer ? "Supports weight, tare & timer" : "Supports weight & tare")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if scaleService.connectingScaleID == discovered.id {
                                ProgressView()
                            } else if scaleService.connectedScaleID == discovered.id {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                            } else if let rssi = discovered.rssi {
                                Text("\(rssi) dBm")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .disabled(scaleService.connectingScaleID != nil)
                }
            }
        } header: {
            HStack {
                Text("Nearby Scales")
                Spacer()
                Button(scaleService.isScanning ? "Stop" : "Scan") {
                    if scaleService.isScanning {
                        scaleService.stopScan()
                    } else {
                        scaleService.startScan()
                    }
                }
                .font(.caption.weight(.semibold))
            }
        }
    }
}
