import Foundation

/// Supported pour-over brewing methods.
public enum BrewMethod: String, CaseIterable, Codable, Identifiable, Sendable {
    case v60 = "V60"
    case chemex = "Chemex"
    case kalitaWave = "Kalita Wave"
    case origami = "Origami"
    case custom = "Custom"

    public var id: String { rawValue }

    public var systemImage: String {
        switch self {
        case .v60: return "triangle.fill"
        case .chemex: return "hourglass"
        case .kalitaWave: return "circle.grid.2x2.fill"
        case .origami: return "star.fill"
        case .custom: return "slider.horizontal.3"
        }
    }

    public var defaultGrindHint: String {
        switch self {
        case .v60: return "Medium-Fine"
        case .chemex: return "Medium-Coarse"
        case .kalitaWave: return "Medium"
        case .origami: return "Medium-Fine"
        case .custom: return "Medium"
        }
    }

    public func localizedName(in locale: Locale) -> String {
        switch self {
        case .v60: return L10n.text("method.v60", locale: locale)
        case .chemex: return L10n.text("method.chemex", locale: locale)
        case .kalitaWave: return L10n.text("method.kalitaWave", locale: locale)
        case .origami: return L10n.text("method.origami", locale: locale)
        case .custom: return L10n.text("method.custom", locale: locale)
        }
    }
}

/// The kind of action performed during a recipe stage.
public enum PourStageKind: String, CaseIterable, Codable, Identifiable, Sendable {
    case bloom = "Bloom"
    case pour = "Pour"
    case swirl = "Swirl"
    case drawdown = "Drawdown"

    public var id: String { rawValue }

    public var systemImage: String {
        switch self {
        case .bloom: return "drop.circle.fill"
        case .pour: return "drop.fill"
        case .swirl: return "arrow.triangle.2.circlepath"
        case .drawdown: return "timer"
        }
    }

    /// Whether this stage adds water to the brewer.
    public var addsWater: Bool {
        switch self {
        case .bloom, .pour: return true
        case .swirl, .drawdown: return false
        }
    }

    public func localizedName(in locale: Locale) -> String {
        switch self {
        case .bloom: return L10n.text("stageKind.bloom", locale: locale)
        case .pour: return L10n.text("stageKind.pour", locale: locale)
        case .swirl: return L10n.text("stageKind.swirl", locale: locale)
        case .drawdown: return L10n.text("stageKind.drawdown", locale: locale)
        }
    }
}

/// A single step inside a pour-over recipe.
///
/// Water targets are stored as a fraction of total brew water (`waterFraction`), so changing
/// dose or coffee-to-water ratio automatically scales every pour stage cleanly.
public struct PourStage: Identifiable, Codable, Equatable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var kind: PourStageKind
    /// Fraction of total brew water added during this stage (0.0 for swirl/drawdown stages).
    public var waterFraction: Double
    /// How long this stage lasts (pour + pause/rest before the next stage begins), in seconds.
    public var durationSeconds: TimeInterval
    /// Guidance note shown to the barista during this stage.
    public var note: String
    /// Optional localization key for built-in stage names.
    public var nameLocalizationKey: String?
    /// Optional localization key for built-in stage coaching notes.
    public var noteLocalizationKey: String?

    public init(
        id: UUID = UUID(),
        name: String,
        kind: PourStageKind,
        waterFraction: Double,
        durationSeconds: TimeInterval,
        note: String = "",
        nameLocalizationKey: String? = nil,
        noteLocalizationKey: String? = nil
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.waterFraction = max(0, waterFraction)
        self.durationSeconds = max(1, durationSeconds)
        self.note = note
        self.nameLocalizationKey = nameLocalizationKey
        self.noteLocalizationKey = noteLocalizationKey
    }

    public func displayName(in locale: Locale) -> String {
        if let key = nameLocalizationKey {
            return L10n.text(key, locale: locale)
        }
        return name
    }

    public func displayNote(in locale: Locale) -> String {
        if let key = noteLocalizationKey {
            return L10n.text(key, locale: locale)
        }
        return note
    }
}

/// A complete pour-over coffee recipe.
public struct BrewRecipe: Identifiable, Codable, Equatable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var author: String
    public var method: BrewMethod
    public var defaultDoseGrams: Double
    /// Parts water per 1 part coffee (e.g. `16.0` for 1:16).
    public var defaultRatio: Double
    public var waterTemperatureCelsius: Int
    public var grindSizeDescription: String
    public var notes: String
    public var stages: [PourStage]
    public var isBuiltIn: Bool
    /// Optional localization key for built-in recipe names.
    public var nameLocalizationKey: String?
    /// Optional localization key for built-in recipe notes.
    public var notesLocalizationKey: String?

    public init(
        id: UUID = UUID(),
        name: String,
        author: String = "",
        method: BrewMethod,
        defaultDoseGrams: Double,
        defaultRatio: Double,
        waterTemperatureCelsius: Int = 94,
        grindSizeDescription: String = "",
        notes: String = "",
        stages: [PourStage],
        isBuiltIn: Bool = false,
        nameLocalizationKey: String? = nil,
        notesLocalizationKey: String? = nil
    ) {
        self.id = id
        self.name = name
        self.author = author
        self.method = method
        self.defaultDoseGrams = max(1, defaultDoseGrams)
        self.defaultRatio = max(1, defaultRatio)
        self.waterTemperatureCelsius = waterTemperatureCelsius
        self.grindSizeDescription = grindSizeDescription.isEmpty ? method.defaultGrindHint : grindSizeDescription
        self.notes = notes
        self.stages = stages
        self.isBuiltIn = isBuiltIn
        self.nameLocalizationKey = nameLocalizationKey
        self.notesLocalizationKey = notesLocalizationKey
    }

    public func displayName(in locale: Locale) -> String {
        if let key = nameLocalizationKey {
            return L10n.text(key, locale: locale)
        }
        return name
    }

    public func displayNotes(in locale: Locale) -> String {
        if let key = notesLocalizationKey {
            return L10n.text(key, locale: locale)
        }
        return notes
    }

    /// Total brew duration across all stages, in seconds.
    public var totalDurationSeconds: TimeInterval {
        stages.reduce(0) { $0 + $1.durationSeconds }
    }

    /// Default target water weight computed from default dose and ratio.
    public var defaultTotalWaterGrams: Double {
        (defaultDoseGrams * defaultRatio).rounded()
    }

    /// Produces auto-scaled stages for a specific coffee dose and ratio.
    public func scaledStages(doseGrams: Double, ratio: Double) -> [ScaledPourStage] {
        RatioCalculator.scaledStages(for: self, doseGrams: doseGrams, ratio: ratio)
    }
}

/// A recipe stage materialized with exact gram targets and start/end timestamps.
public struct ScaledPourStage: Identifiable, Equatable, Hashable, Sendable {
    public let id: UUID
    public let index: Int
    public let stage: PourStage
    /// Water added during this stage alone, in grams.
    public let stageWaterGrams: Double
    /// Cumulative target scale weight at the end of this stage, in grams.
    public let cumulativeTargetGrams: Double
    /// Scheduled start time from brew start (t = 0), in seconds.
    public let startTimeSeconds: TimeInterval
    /// Scheduled end time from brew start, in seconds.
    public let endTimeSeconds: TimeInterval

    /// Suggested pour rate (g/s) if pouring steadily across half or all of the stage.
    public var suggestedFlowRateGramsPerSecond: Double? {
        guard stageWaterGrams > 0, stage.durationSeconds > 0 else { return nil }
        // For bloom, pouring usually happens in the first ~12s; for regular pours, across ~65% of stage window.
        let activePourWindow = stage.kind == .bloom
            ? min(12.0, stage.durationSeconds)
            : max(8.0, stage.durationSeconds * 0.65)
        return stageWaterGrams / activePourWindow
    }
}
