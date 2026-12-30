import SwiftUI

struct SettingsSheet: View {
    @Bindable var settings: AppSettings
    let onSettingsChanged: () -> Void
    let onPreviewTargetFeedback: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let activeLocale = settings.appLanguage.locale

        NavigationStack {
            Form {
                Section(L10n.text("settings.section.language", locale: activeLocale)) {
                    Picker(L10n.text("settings.languagePicker", locale: activeLocale), selection: $settings.appLanguage) {
                        ForEach(AppLanguage.allCases) { language in
                            Text(language.displayName(in: activeLocale)).tag(language)
                        }
                    }
                }
                .listRowBackground(BrewTheme.cardSurface)

                Section {
                    Toggle(L10n.text("brew.autoStartToggle", locale: activeLocale), isOn: $settings.autoStartEnabled)

                    if settings.autoStartEnabled {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(L10n.text("settings.pourThreshold", locale: activeLocale))
                                Spacer()
                                Text("\(String(format: "%.1f", settings.autoStartThresholdGrams)) g")
                                    .monospacedDigit()
                                    .foregroundStyle(BrewTheme.secondaryText)
                            }
                            Slider(
                                value: $settings.autoStartThresholdGrams,
                                in: 0.5...5.0,
                                step: 0.5
                            )
                            .tint(BrewTheme.accent)
                        }
                    }

                    Toggle(L10n.text("settings.syncScaleTimer", locale: activeLocale), isOn: $settings.syncScaleTimer)
                } header: {
                    Text(L10n.text("settings.section.automation", locale: activeLocale))
                } footer: {
                    Text(L10n.text("settings.automationFooter", locale: activeLocale))
                }
                .listRowBackground(BrewTheme.cardSurface)

                Section {
                    Toggle(L10n.text("settings.targetGreenScreen", locale: activeLocale), isOn: $settings.targetGreenFeedbackEnabled)
                    Toggle(L10n.text("settings.soundEffects", locale: activeLocale), isOn: $settings.soundEffectsEnabled)
                    Toggle(L10n.text("settings.haptics", locale: activeLocale), isOn: $settings.hapticsEnabled)
                    Toggle(L10n.text("settings.keepAwake", locale: activeLocale), isOn: $settings.keepScreenAwakeWhileBrewing)

                    Button {
                        onPreviewTargetFeedback()
                    } label: {
                        Label(
                            L10n.text("settings.testTargetFeedback", locale: activeLocale),
                            systemImage: "bell.and.waves.left.and.right"
                        )
                        .foregroundStyle(BrewTheme.targetReachedAccent)
                    }
                } header: {
                    Text(L10n.text("settings.section.feedback", locale: activeLocale))
                } footer: {
                    Text(L10n.text("settings.feedbackFooter", locale: activeLocale))
                }
                .listRowBackground(BrewTheme.cardSurface)

                Section(L10n.text("settings.section.about", locale: activeLocale)) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Acaia Pearl Brew")
                            .font(.headline)
                            .foregroundStyle(BrewTheme.primaryText)
                        Text(L10n.text("settings.aboutDescription", locale: activeLocale))
                            .font(.caption)
                            .foregroundStyle(BrewTheme.secondaryText)
                    }
                    .padding(.vertical, 2)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(L10n.text("settings.thirdPartyNotice", locale: activeLocale))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(BrewTheme.primaryText)
                        Text("Acaia SDK — Copyright 2026 Acaia Corp. Licensed under the Apache License, Version 2.0.")
                            .font(.caption)
                            .foregroundStyle(BrewTheme.secondaryText)
                    }
                    .padding(.vertical, 2)
                }
                .listRowBackground(BrewTheme.cardSurface)
            }
            .scrollContentBackground(.hidden)
            .background(BrewTheme.canvasBackground)
            .navigationTitle(L10n.text("nav.settings", locale: activeLocale))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text("common.done", locale: activeLocale)) {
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
