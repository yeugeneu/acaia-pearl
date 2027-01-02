import Foundation
import Observation

/// User preferences persisted in `UserDefaults`.
@MainActor
@Observable
public final class AppSettings {
    private static let autoStartKey = "acaia_pearl_auto_start_v1"
    private static let thresholdKey = "acaia_pearl_auto_start_threshold_v1"
    private static let hapticsKey = "acaia_pearl_haptics_v1"
    private static let keepAwakeKey = "acaia_pearl_keep_awake_v1"
    private static let syncScaleTimerKey = "acaia_pearl_sync_timer_v1"
    private static let appLanguageKey = "acaia_pearl_app_language_v1"
    private static let soundEffectsKey = "acaia_pearl_sound_effects_v1"
    private static let targetGreenFeedbackKey = "acaia_pearl_target_green_feedback_v1"

    /// Display language override (Follow System, English, or Traditional Chinese).
    public var appLanguage: AppLanguage {
        didSet { defaults.set(appLanguage.rawValue, forKey: Self.appLanguageKey) }
    }

    /// When enabled, starting a guided brew sends tare + timer reset and waits for first pour.
    public var autoStartEnabled: Bool {
        didSet { defaults.set(autoStartEnabled, forKey: Self.autoStartKey) }
    }

    /// Grams of poured water needed to trigger auto-start while armed.
    public var autoStartThresholdGrams: Double {
        didSet { defaults.set(autoStartThresholdGrams, forKey: Self.thresholdKey) }
    }

    /// Enables haptic cues for auto-start, approaching targets, stage completions, and countdowns.
    public var hapticsEnabled: Bool {
        didSet { defaults.set(hapticsEnabled, forKey: Self.hapticsKey) }
    }

    /// Plays gentle café chimes when reaching target water weight and brew milestones.
    public var soundEffectsEnabled: Bool {
        didSet { defaults.set(soundEffectsEnabled, forKey: Self.soundEffectsKey) }
    }

    /// Washes the entire brew screen in soft sage green when target water weight is reached.
    public var targetGreenFeedbackEnabled: Bool {
        didSet { defaults.set(targetGreenFeedbackEnabled, forKey: Self.targetGreenFeedbackKey) }
    }

    /// Prevents the iPhone display from dimming or locking while a brew is armed or active.
    public var keepScreenAwakeWhileBrewing: Bool {
        didSet { defaults.set(keepScreenAwakeWhileBrewing, forKey: Self.keepAwakeKey) }
    }

    /// Sends start/stop/reset commands to the Acaia scale's built-in hardware timer.
    public var syncScaleTimer: Bool {
        didSet { defaults.set(syncScaleTimer, forKey: Self.syncScaleTimerKey) }
    }

    @ObservationIgnored private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let savedLang = defaults.string(forKey: Self.appLanguageKey),
           let parsed = AppLanguage(rawValue: savedLang) {
            self.appLanguage = parsed
        } else {
            self.appLanguage = .system
        }
        self.autoStartEnabled = defaults.object(forKey: Self.autoStartKey) as? Bool ?? true
        let savedThreshold = defaults.double(forKey: Self.thresholdKey)
        self.autoStartThresholdGrams = savedThreshold >= 0.5 ? savedThreshold : 1.5
        self.hapticsEnabled = defaults.object(forKey: Self.hapticsKey) as? Bool ?? true
        self.soundEffectsEnabled = defaults.object(forKey: Self.soundEffectsKey) as? Bool ?? true
        self.targetGreenFeedbackEnabled = defaults.object(forKey: Self.targetGreenFeedbackKey) as? Bool ?? true
        self.keepScreenAwakeWhileBrewing = defaults.object(forKey: Self.keepAwakeKey) as? Bool ?? true
        self.syncScaleTimer = defaults.object(forKey: Self.syncScaleTimerKey) as? Bool ?? true
    }

    public var engineConfig: BrewEngineConfig {
        BrewEngineConfig(autoStartThresholdGrams: autoStartThresholdGrams)
    }
}
