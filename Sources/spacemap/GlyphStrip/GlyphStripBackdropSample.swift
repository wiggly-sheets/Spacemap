import CoreGraphics
import CoreImage
import Foundation

/// The bar pixels under the strip, captured from the windows below it, so a
/// strip drawing over menu bar items can hide those items and still blend into
/// the bar.
enum GlyphStripBackdropSample {
    /// Screen Recording is what lets a process read pixels that other
    /// processes drew; without it the capture comes back blank.
    static var isPermitted: Bool { CGPreflightScreenCaptureAccess() }

    private static var requestedPermission = false

    /// Ask once per launch, so a strip that cannot sample yet still covers the
    /// items instead of staying transparent.
    static func requestPermission() {
        guard !requestedPermission else { return }
        requestedPermission = true
        CGRequestScreenCaptureAccess()
    }

    /// What the bar shows inside `rect` under `windowID`, or nil when the
    /// system refuses (no Screen Recording permission, window not on screen).
    static func image(rect: CGRect, belowWindow windowID: Int) -> CGImage? {
        guard let capture = legacyCapture?(rect, 4, UInt32(windowID), 9)?.takeRetainedValue() else {
            return nil
        }
        return softened(capture)
    }

    /// The capture brings back whatever item sits under the strip. Blurring it
    /// leaves the bar's own colour, so the glyphs stay legible.
    private static let context = CIContext()

    private static func softened(_ image: CGImage) -> CGImage {
        let input = CIImage(cgImage: image)
        guard let blurred = CIFilter(
            name: "CIGaussianBlur",
            parameters: [kCIInputImageKey: input.clampedToExtent(), kCIInputRadiusKey: 12]
        )?.outputImage else { return image }
        return context.createCGImage(blurred, from: input.extent) ?? image
    }

    /// AppKit frames grow up from the bottom of the primary display; the window
    /// list takes rects that grow down from its top.
    static func quartzRect(appKitFrame: CGRect, quartzTop: CGFloat) -> CGRect {
        CGRect(
            x: appKitFrame.minX,
            y: quartzTop - appKitFrame.maxY,
            width: appKitFrame.width,
            height: appKitFrame.height
        )
    }

    /// The SDK hides `CGWindowListCreateImage` but the system still exports
    /// it. The thumbnail capture uses the same symbol for off-screen windows.
    private static let legacyCapture: LegacyCapture? = {
        guard let handle = dlopen(
            "/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics",
            RTLD_NOW
        ), let symbol = dlsym(handle, "CGWindowListCreateImage") else { return nil }
        return unsafeBitCast(symbol, to: LegacyCapture.self)
    }()
}

private typealias LegacyCapture =
    @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
