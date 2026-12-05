import CoreGraphics
import Foundation

@available(macOS 14.0, *)
extension ThumbnailCache {
    /// ScreenCaptureKit refuses windows that are not on screen on macOS 27
    /// (-3811), so a window on another space falls back to this symbol, which
    /// the SDK hides but the system still exports.
    static func legacyWindowImage(windowID: CGWindowID) -> CGImage? {
        legacyCaptureImage?(.null, 1, windowID, 8)?.takeRetainedValue()
    }

    private static let legacyCaptureImage: LegacyCapture? = {
        guard let handle = dlopen(
            "/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics",
            RTLD_NOW
        ), let symbol = dlsym(handle, "CGWindowListCreateImage") else { return nil }
        return unsafeBitCast(symbol, to: LegacyCapture.self)
    }()
}

@available(macOS 14.0, *)
private typealias LegacyCapture =
    @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
