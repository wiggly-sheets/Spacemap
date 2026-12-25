import SwiftUI

/// Motion curve for HUD changes. Paired with `HUDAnimationSpeed`, which scales
/// the whole duration; the curve alone does not fix how long a change runs.
enum HUDAnimationStyle: String, CaseIterable, Identifiable, Equatable {
    case natural
    case springy
    case fast

    var id: String { rawValue }

    var label: String {
        switch self {
        case .natural: return "Natural"
        case .springy: return "Springy"
        case .fast: return "Snappy"
        }
    }

    /// Drives SwiftUI state changes: cell focus, add, delete.
    func animation(speed: HUDAnimationSpeed) -> Animation {
        let duration = baseDuration * speed.multiplier
        switch self {
        case .natural: return .easeInOut(duration: duration)
        case .springy: return .spring(response: duration, dampingFraction: 0.42)
        case .fast: return .easeOut(duration: duration)
        }
    }

    /// Panel fade, slide, and scale duration, in seconds.
    func duration(speed: HUDAnimationSpeed) -> TimeInterval {
        baseDuration * speed.multiplier
    }

    private var baseDuration: TimeInterval {
        switch self {
        case .natural: return 0.28
        case .springy: return 0.42
        case .fast: return 0.14
        }
    }
}

/// Overall length of an animation, independent of its curve. Multiplies the
/// style's base duration, so every entrance and cell change speeds up together.
enum HUDAnimationSpeed: String, CaseIterable, Identifiable, Equatable {
    case regular
    case fast
    case veryFast
    case slow
    case verySlow

    var id: String { rawValue }

    var label: String {
        switch self {
        case .regular: return "Regular"
        case .fast: return "Fast"
        case .veryFast: return "Very Fast"
        case .slow: return "Slow"
        case .verySlow: return "Very Slow"
        }
    }

    var multiplier: Double {
        switch self {
        case .regular: return 1
        case .fast: return 0.65
        case .veryFast: return 0.4
        case .slow: return 1.6
        case .verySlow: return 2.4
        }
    }
}

/// How focus moves between spaces in the HUD.
enum HUDSpaceTransition: String, CaseIterable, Identifiable, Equatable {
    case fade
    case slide
    case none

    var id: String { rawValue }

    var label: String {
        switch self {
        case .fade: return "Fade"
        case .slide: return "Slide"
        case .none: return "None"
        }
    }
}

/// How the HUD panel arrives and leaves. Kept separate from timing so a fast
/// fade and a slow slide can share the same motion scale.
enum HUDEntranceStyle: String, CaseIterable, Identifiable, Equatable {
    case fade
    case slideFromLeft
    case slideFromRight
    case slideFromTop
    case slideFromBottom
    case scale
    case grow
    case contract

    var id: String { rawValue }

    var label: String {
        switch self {
        case .fade: return "Fade"
        case .slideFromLeft: return "Slide from Left"
        case .slideFromRight: return "Slide from Right"
        case .slideFromTop: return "Slide from Top"
        case .slideFromBottom: return "Slide from Bottom"
        case .scale: return "Scale"
        case .grow: return "Grow"
        case .contract: return "Contract"
        }
    }

    /// Starting content scale for the styles that scale the drawn HUD, or nil
    /// when the panel moves its frame instead. Below 1 grows into place; above 1
    /// starts larger and contracts.
    var contentScale: CGFloat? {
        switch self {
        case .scale: return 0.85
        case .grow: return 0.55
        case .contract: return 1.2
        case .fade, .slideFromLeft, .slideFromRight, .slideFromTop, .slideFromBottom: return nil
        }
    }
}
