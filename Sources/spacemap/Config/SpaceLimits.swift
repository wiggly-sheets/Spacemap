import Foundation

/// The macOS space limit is 16. yabai can add more through an undocumented
/// API, so Spacemap allows a cautious extension above it with a warning.
enum SpaceLimits {
    static let standard = 1...16
    static let maximum = 1...32

    static func isBeyondStandard(_ space: Int) -> Bool {
        space > standard.upperBound
    }

    static let beyondWarning = "Above 16 is past the macOS limit. yabai creates it with an undocumented API, and a macOS update can break it."
}
