import SwiftUI

/// Ultra-light, airy "Coffee Palette":
/// Foam (#EBE9DF), Latte (#D4C2B2), Cappuccino (#B8978C), London Fog (#C6C0BD), Mocha (#A38F85)
/// resting on a soft warm milk canvas (#F7F3F0).
public enum BrewTheme {
    // MARK: - Core Reference Swatches

    /// Foam — #EBE9DF
    public static let foam = Color(red: 0.922, green: 0.914, blue: 0.875)

    /// Latte — #D4C2B2
    public static let latte = Color(red: 0.831, green: 0.761, blue: 0.698)

    /// Cappuccino — #B8978C
    public static let cappuccino = Color(red: 0.722, green: 0.592, blue: 0.549)

    /// London Fog — #C6C0BD
    public static let londonFog = Color(red: 0.776, green: 0.753, blue: 0.741)

    /// Mocha — #A38F85
    public static let mocha = Color(red: 0.639, green: 0.561, blue: 0.522)

    // MARK: - Semantic Tokens

    /// Airy warm milk canvas (#F7F3F0) matching the palette backdrop.
    public static let canvasBackground = Color(red: 0.969, green: 0.953, blue: 0.941)

    /// Light sunlit cream card surface (#FDFBF9).
    public static let cardSurface = Color(red: 0.992, green: 0.984, blue: 0.976)

    /// Soft Foam fill (#EBE9DF) for secondary containers, tracks, and inactive badges.
    public static let elevatedSurface = foam

    /// Primary Mocha accent (#A38F85) for buttons, active indicators, and sliders.
    public static let accent = mocha

    /// Soft Latte highlight (#D4C2B2).
    public static let cremaGold = latte

    /// Soft deep mocha-charcoal ink (#4A3F3A) for crisp, gentle readability.
    public static let primaryText = Color(red: 0.290, green: 0.247, blue: 0.227)

    /// Muted mocha secondary text (#84736B).
    public static let secondaryText = Color(red: 0.518, green: 0.451, blue: 0.420)

    /// Delicate London Fog hairline card border (#C6C0BD at 45%).
    public static let cardBorder = londonFog.opacity(0.45)

    /// Soft powdery sage-foam for connected / target reached states (#8F9D89).
    public static let sage = Color(red: 0.561, green: 0.616, blue: 0.537)

    /// Serene pastel sage-matcha full-screen canvas tint when target water weight is reached (#E2ECE0).
    public static let targetReachedCanvas = Color(red: 0.886, green: 0.925, blue: 0.878)

    /// Airy sage-white card surface while holding at target weight (#F2F7F0).
    public static let targetReachedCard = Color(red: 0.949, green: 0.969, blue: 0.941)

    /// Refined botanical sage accent for target-reached borders, checkmarks, and progress bar (#6A8767).
    public static let targetReachedAccent = Color(red: 0.416, green: 0.529, blue: 0.404)

    /// Subtle sage border for cards while at target weight.
    public static let targetReachedBorder = targetReachedAccent.opacity(0.45)

    /// Warm Latte tone for "slow down / approaching target" cues (#C4AA94).
    public static let honeyWarning = Color(red: 0.769, green: 0.667, blue: 0.580)

    /// Dusty Cappuccino (#B8978C) for armed / waiting-for-pour cues.
    public static let terracotta = cappuccino

    /// Soft misty London Fog (#A69F9B) for calm drawdown stage.
    public static let spicedPlum = Color(red: 0.651, green: 0.624, blue: 0.608)

    /// Whisper-soft warm shadow for floating light cards.
    public static let cardShadow = Color(red: 0.639, green: 0.561, blue: 0.522, opacity: 0.08)

    /// Delicate cream-to-foam wash for hero telemetry cards.
    public static var heroGradient: LinearGradient {
        LinearGradient(
            colors: [
                cardSurface,
                foam.opacity(0.55),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Soft sage-to-cream wash for hero telemetry card when target water weight is reached.
    public static var targetReachedHeroGradient: LinearGradient {
        LinearGradient(
            colors: [
                targetReachedCard,
                targetReachedCanvas.opacity(0.85),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

/// Reusable light, airy card container with subtle London Fog hairline border and whisper shadow.
struct CozyCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 18
    var padding: CGFloat = 16
    var useHeroGradient: Bool = false

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(useHeroGradient ? AnyShapeStyle(BrewTheme.heroGradient) : AnyShapeStyle(BrewTheme.cardSurface))
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(BrewTheme.cardBorder, lineWidth: 1)
            }
            .shadow(color: BrewTheme.cardShadow, radius: 10, x: 0, y: 4)
    }
}

extension View {
    func cozyCard(cornerRadius: CGFloat = 18, padding: CGFloat = 16, hero: Bool = false) -> some View {
        modifier(CozyCardModifier(cornerRadius: cornerRadius, padding: padding, useHeroGradient: hero))
    }
}
