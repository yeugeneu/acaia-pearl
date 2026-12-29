import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Organic minimalist warm linen, greige plaster, natural oak, and muted sage palette
/// inspired by sunlit Japandi interiors—adapting gracefully between Light and Dark Mode.
public enum BrewTheme {
    /// Warm plaster greige in Light Mode; soft charcoal walnut in Dark Mode.
    public static let canvasBackground = adaptive(
        light: (0.918, 0.898, 0.863), // #EAE5DC
        dark:  (0.110, 0.098, 0.086)  // #1C1916
    )

    /// Sunlit bouclé ivory linen card surface in Light Mode; smoked oak in Dark Mode.
    public static let cardSurface = adaptive(
        light: (0.969, 0.957, 0.937), // #F7F4EF
        dark:  (0.149, 0.133, 0.118)  // #26221E
    )

    /// Woven oatmeal taupe secondary fill in Light Mode; warm umber stone in Dark Mode.
    public static let elevatedSurface = adaptive(
        light: (0.875, 0.847, 0.800), // #DFD8CC
        dark:  (0.192, 0.173, 0.149)  // #312C26
    )

    /// Natural oak wood accent in Light Mode; warm sunlit rattan-oak in Dark Mode.
    public static let accent = adaptive(
        light: (0.522, 0.384, 0.267), // #856244
        dark:  (0.659, 0.525, 0.396)  // #A88665
    )

    /// Soft woven rattan secondary highlight.
    public static let cremaGold = adaptive(
        light: (0.655, 0.561, 0.447), // #A78F72
        dark:  (0.769, 0.659, 0.510)  // #C4A882
    )

    /// Deep walnut shadow ink in Light Mode; soft ivory linen text in Dark Mode.
    public static let primaryText = adaptive(
        light: (0.212, 0.169, 0.133), // #362B22
        dark:  (0.949, 0.929, 0.902)  // #F2EDE6
    )

    /// Warm stone taupe secondary text in Light Mode; soft greige in Dark Mode.
    public static let secondaryText = adaptive(
        light: (0.431, 0.392, 0.345), // #6E6458
        dark:  (0.678, 0.639, 0.592)  // #ADA397
    )

    /// Subtle sand-taupe hairline border in Light Mode; muted taupe-charcoal in Dark Mode.
    public static let cardBorder = adaptive(
        light: (0.827, 0.792, 0.741), // #D3CABD
        dark:  (0.243, 0.216, 0.188)  // #3E3730
    )

    /// Earthy muted olive-sage for target reached / connected status.
    public static let sage = adaptive(
        light: (0.388, 0.439, 0.357), // #63705B
        dark:  (0.557, 0.608, 0.506)  // #8E9B81
    )

    /// Warm wheat-rattan tone for "slow down / approaching target" cues.
    public static let honeyWarning = adaptive(
        light: (0.663, 0.514, 0.286), // #A98349
        dark:  (0.788, 0.655, 0.439)  // #C9A770
    )

    /// Matte clay ceramic tone for armed / waiting-for-pour banner.
    public static let terracotta = adaptive(
        light: (0.604, 0.447, 0.329), // #9A7254
        dark:  (0.722, 0.573, 0.447)  // #B89272
    )

    /// Calm warm driftwood stone for drawdown stage.
    public static let spicedPlum = adaptive(
        light: (0.478, 0.435, 0.408), // #7A6F68
        dark:  (0.620, 0.576, 0.545)  // #9E938B
    )

    /// Ultra-soft diffuse daylight shadow for linen cards.
    public static let cardShadow = adaptive(
        light: (0.235, 0.192, 0.145, 0.06),
        dark:  (0.000, 0.000, 0.000, 0.26)
    )

    /// Airy sunlit linen-to-plaster sheen for hero telemetry cards.
    public static var heroGradient: LinearGradient {
        LinearGradient(
            colors: [
                cardSurface,
                elevatedSurface.opacity(0.32),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private static func adaptive(
        light: (Double, Double, Double),
        dark: (Double, Double, Double)
    ) -> Color {
        adaptive(light: (light.0, light.1, light.2, 1.0), dark: (dark.0, dark.1, dark.2, 1.0))
    }

    private static func adaptive(
        light: (Double, Double, Double, Double),
        dark: (Double, Double, Double, Double)
    ) -> Color {
        #if canImport(UIKit)
        Color(uiColor: UIColor { traits in
            let c = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: c.3)
        })
        #else
        Color(red: light.0, green: light.1, blue: light.2, opacity: light.3)
        #endif
    }
}

/// Reusable organic linen card container modifier with soft sand border and diffuse daylight shadow.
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
            .shadow(color: BrewTheme.cardShadow, radius: 12, x: 0, y: 4)
    }
}

extension View {
    func cozyCard(cornerRadius: CGFloat = 18, padding: CGFloat = 16, hero: Bool = false) -> some View {
        modifier(CozyCardModifier(cornerRadius: cornerRadius, padding: padding, useHeroGradient: hero))
    }
}
