import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Warm, cozy pour-over café color palette adapting gracefully between Light ("Warm Morning Linen")
/// and Dark ("Evening Espresso Bar") appearances.
public enum BrewTheme {
    /// Warm oat-linen background in Light Mode; deep espresso roast in Dark Mode.
    public static let canvasBackground = adaptive(
        light: (0.969, 0.945, 0.910), // #F7F1E8
        dark:  (0.102, 0.078, 0.067)  // #1A1411
    )

    /// Soft cream card surface in Light Mode; dark walnut in Dark Mode.
    public static let cardSurface = adaptive(
        light: (1.000, 0.984, 0.961), // #FFFBF5
        dark:  (0.149, 0.118, 0.102)  // #261E1A
    )

    /// Warm sand secondary fill in Light Mode; roasted cocoa in Dark Mode.
    public static let elevatedSurface = adaptive(
        light: (0.937, 0.898, 0.847), // #EFE5D8
        dark:  (0.196, 0.153, 0.133)  // #322722
    )

    /// Primary roasted copper-caramel accent.
    public static let accent = adaptive(
        light: (0.722, 0.365, 0.169), // #B85D2B
        dark:  (0.898, 0.553, 0.306)  // #E58D4E
    )

    /// Secondary golden crema highlight.
    public static let cremaGold = adaptive(
        light: (0.784, 0.541, 0.231), // #C88A3B
        dark:  (0.910, 0.694, 0.361)  // #E8B15C
    )

    /// Deep roasted espresso ink in Light Mode; warm steamed milk cream in Dark Mode.
    public static let primaryText = adaptive(
        light: (0.165, 0.114, 0.086), // #2A1D16
        dark:  (0.965, 0.929, 0.894)  // #F6EDE4
    )

    /// Soft mocha muted text in Light Mode; warm latte in Dark Mode.
    public static let secondaryText = adaptive(
        light: (0.455, 0.369, 0.318), // #745E51
        dark:  (0.722, 0.639, 0.580)  // #B8A394
    )

    /// Delicate biscuit hairline border in Light Mode; warm charcoal in Dark Mode.
    public static let cardBorder = adaptive(
        light: (0.902, 0.847, 0.780), // #E6D8C7
        dark:  (0.243, 0.188, 0.157)  // #3E3028
    )

    /// Warm sage green for target reached / connected status.
    public static let sage = adaptive(
        light: (0.306, 0.478, 0.357), // #4E7A5B
        dark:  (0.486, 0.710, 0.545)  // #7CB58B
    )

    /// Honey amber for "slow down / approaching target" cues.
    public static let honeyWarning = adaptive(
        light: (0.780, 0.518, 0.141), // #C78424
        dark:  (0.941, 0.710, 0.337)  // #F0B556
    )

    /// Warm terracotta for armed / waiting-for-pour banner.
    public static let terracotta = adaptive(
        light: (0.753, 0.424, 0.278), // #C06C47
        dark:  (0.910, 0.573, 0.420)  // #E8926B
    )

    /// Cozy spiced plum-cocoa for drawdown stage.
    public static let spicedPlum = adaptive(
        light: (0.482, 0.337, 0.408), // #7B5668
        dark:  (0.710, 0.549, 0.627)  // #B58CA0
    )

    /// Soft warm shadow for cards.
    public static let cardShadow = adaptive(
        light: (0.290, 0.180, 0.100, 0.07),
        dark:  (0.000, 0.000, 0.000, 0.28)
    )

    /// Subtle warm top-to-bottom sheen for hero telemetry cards.
    public static var heroGradient: LinearGradient {
        LinearGradient(
            colors: [
                cardSurface,
                elevatedSurface.opacity(0.45),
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

/// Reusable warm café card container modifier with soft border and subtle shadow.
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
