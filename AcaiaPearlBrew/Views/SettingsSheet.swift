import SwiftUI

struct SettingsSheet: View {
    @Bindable var settings: AppSettings
    let onSettingsChanged: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Auto-Tare & Auto-Start on First Pour", isOn: $settings.autoStartEnabled)

                    if settings.autoStartEnabled {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Pour Detection Threshold")
                                Spacer()
                                Text("\(String(format: "%.1f", settings.autoStartThresholdGrams)) g")
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                            Slider(
                                value: $settings.autoStartThresholdGrams,
                                in: 0.5...5.0,
                                step: 0.5
                            )
                        }
                    }

                    Toggle("Sync Acaia Hardware Timer", isOn: $settings.syncScaleTimer)
                } header: {
                    Text("Brew Automation")
                } footer: {
                    Text("When armed, the app sends Tare + Timer Reset to your Acaia scale and starts brewing as soon as water weight rises above the threshold.")
                }

                Section("Feedback & Display") {
                    Toggle("Haptic Pour Cues", isOn: $settings.hapticsEnabled)
                    Toggle("Keep Screen Awake While Brewing", isOn: $settings.keepScreenAwakeWhileBrewing)
                }

                Section("About & Open-Source Licenses") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Acaia Pearl Brew")
                            .font(.headline)
                        Text("Built with the official unified AcaiaSDK for Core Bluetooth connectivity with Acaia Pearl, Pearl S, Lunar, Pyxis, and Onyx scales.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Third-Party Notice")
                            .font(.subheadline.weight(.semibold))
                        Text("Acaia SDK — Copyright 2026 Acaia Corp. Licensed under the Apache License, Version 2.0.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        onSettingsChanged()
                        dismiss()
                    }
                }
            }
            .onChange(of: settings.autoStartThresholdGrams) { _, _ in
                onSettingsChanged()
            }
        }
    }
}
