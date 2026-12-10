import CoreGraphics
import Foundation

/// `CGWindowListCreateImage` is hidden from the SDK but still exported by the
/// system. Two callers need it: a window thumbnail for a window on another
/// space, which ScreenCaptureKit refuses on macOS 27, and the glyph strip's
/// menu-bar sample.
enum LegacyWindowCapture {
    /// `CGWindowListOption` bits. The raw values are the historical constants.
    enum ListOption: UInt32 {
        /// Only windows on screen below `windowID`: what the strip samples.
        case onScreenBelowWindow = 4
        /// The named window itself, wherever it is.
        case includingWindow = 8
    }

    /// `CGWindowImageOption` bits. The raw values are the historical constants.
    struct ImageOptions: OptionSet {
        let rawValue: UInt32
        /// Drop the window's frame and shadow.
        static let boundsIgnoreFraming = ImageOptions(rawValue: 1)
        /// Full pixel density instead of the nominal resolution.
        static let bestResolution = ImageOptions(rawValue: 8)
        /// What both callers want: window content only, at full density.
        static let windowContent: ImageOptions = [.boundsIgnoreFraming, .bestResolution]
    }

    /// The capture, or nil when the system no longer exports the symbol or the
    /// window server refuses the request.
    static func image(
        rect: CGRect,
        listOption: ListOption,
        windowID: Int,
        imageOptions: ImageOptions = .windowContent
    ) -> CGImage? {
        capture?(rect, listOption.rawValue, UInt32(windowID), imageOptions.rawValue)?.takeRetainedValue()
    }

    private typealias Capture = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?

    private static let capture: Capture? = {
        guard let handle = dlopen(
            "/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics",
            RTLD_NOW
        ), let symbol = dlsym(handle, "CGWindowListCreateImage") else { return nil }
        return unsafeBitCast(symbol, to: Capture.self)
    }()
}