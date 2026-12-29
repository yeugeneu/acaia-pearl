import Foundation

/// Supported app display languages.
public enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system = "system"
    case english = "en"
    case traditionalChinese = "zh-Hant"

    public var id: String { rawValue }

    /// The `Locale` injected into SwiftUI's environment and used by `L10n`.
    public var locale: Locale {
        switch self {
        case .system:
            return .autoupdatingCurrent
        case .english:
            return Locale(identifier: "en")
        case .traditionalChinese:
            return Locale(identifier: "zh-Hant")
        }
    }

    /// Native display name shown in the language picker.
    public func displayName(in locale: Locale) -> String {
        switch self {
        case .system:
            return L10n.text("language.system", locale: locale)
        case .english:
            return "English"
        case .traditionalChinese:
            return "繁體中文"
        }
    }
}

/// Locale-aware lookup helper backed by `Localizable.xcstrings`.
///
/// Using `LocalizedStringResource` with an explicit `Locale` ensures both SwiftUI views and
/// programmatic strings (recipes, guidance banners, cues) switch immediately when the user
/// toggles language in Settings—while also respecting iOS system language by default.
public enum L10n {
    public static func text(_ key: String, locale: Locale = .autoupdatingCurrent) -> String {
        let resource = LocalizedStringResource(
            String.LocalizationValue(stringLiteral: key),
            locale: locale,
            bundle: .main
        )
        return String(localized: resource)
    }

    public static func format(_ key: String, locale: Locale = .autoupdatingCurrent, _ arguments: CVarArg...) -> String {
        let template = text(key, locale: locale)
        return String(format: template, locale: locale, arguments: arguments)
    }
}
