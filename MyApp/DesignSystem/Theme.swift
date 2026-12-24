import SwiftUI

/// Shared design tokens. The app leans on system styles (SF Pro, system
/// backgrounds, Liquid Glass controls) so it feels native; these are the
/// few values the system doesn't decide for us.
/// Kept free of app-specific code so later apps can copy this folder.
enum Theme {
    /// The single accent color (deep green, reads as "done").
    /// Defined as AccentColor in Assets, so it's also the app-wide tint.
    static let accent = Color.accentColor

    enum Spacing {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 16
        static let l: CGFloat = 24
        static let xl: CGFloat = 32
    }

    /// Minimum height for anything tappable. Larger than Apple's 44pt
    /// minimum because people use the app with wet or full hands.
    static let minTapSize: CGFloat = 56
}
