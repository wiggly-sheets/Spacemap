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
        guard let capture = LegacyWindowCapture.image(
            rect: rect,
            listOption: .onScreenBelowWindow,
            windowID: windowID
        ) else { return nil }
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
}

/// The strip's one capture of the bar under it. It keeps the image and the rect
/// it came from, so a frame pass over an unchanged frame skips the window-server
/// round trip.
final class GlyphStripBackdropSampler {
    typealias Capture = (_ rect: CGRect, _ windowID: Int) -> CGImage?

    private(set) var image: CGImage?
    private var capturedRect = CGRect.null
    private let capture: Capture

    init(capture: @escaping Capture = GlyphStripBackdropSample.image) {
        self.capture = capture
    }

    /// Captures the bar under `rect`. False when the cached image still covers
    /// the same rect, so the caller keeps the pixels it already draws.
    @discardableResult
    func refresh(rect: CGRect, belowWindow windowID: Int, force: Bool = false) -> Bool {
        guard force || rect != capturedRect || image == nil else { return false }
        capturedRect = rect
        image = capture(rect, windowID)
        return true
    }

    func clear() {
        image = nil
        capturedRect = .null
    }
}