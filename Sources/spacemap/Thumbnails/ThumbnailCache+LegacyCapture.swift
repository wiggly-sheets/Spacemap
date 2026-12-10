import CoreGraphics

@available(macOS 14.0, *)
extension ThumbnailCache {
    /// ScreenCaptureKit refuses windows that are not on screen on macOS 27
    /// (-3811), so a window on another space falls back to the system's
    /// unexported capture symbol.
    static func legacyWindowImage(windowID: CGWindowID) -> CGImage? {
        LegacyWindowCapture.image(
            rect: .null,
            listOption: .includingWindow,
            windowID: Int(windowID)
        )
    }
}