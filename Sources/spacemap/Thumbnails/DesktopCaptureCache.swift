import CoreGraphics
import Foundation

/// Desktop pictures rarely change, so one capture serves every preview that
/// asks for the same display at the same size.
@available(macOS 14.0, *)
actor DesktopCaptureCache {
    static let shared = DesktopCaptureCache()
    private var images: [String: CGImage] = [:]
    private var storedAt: [String: Date] = [:]
    private static let maxAge: TimeInterval = 30

    nonisolated func key(for frame: ThumbnailCache.FrameKey, size: CGSize) -> String {
        "\(frame.x),\(frame.y),\(frame.width)x\(frame.height)@\(Int(size.width))x\(Int(size.height))"
    }

    func image(for key: String) -> CGImage? {
        prune()
        return images[key]
    }

    /// Wallpapers are tens of megabytes, so an unused display is dropped after
    /// the same window the HUD thumbnails use.
    private func prune() {
        let cutoff = Date().addingTimeInterval(-Self.maxAge)
        storedAt = storedAt.filter { $0.value > cutoff }
        images = images.filter { storedAt[$0.key] != nil }
    }

    func store(_ image: CGImage, for key: String) {
        // Each entry is one full-display bitmap (tens of MB), so keep two.
        prune()
        if images.count >= 2,
           let oldest = storedAt.min(by: { $0.value < $1.value })?.key {
            images[oldest] = nil
            storedAt[oldest] = nil
        }
        images[key] = image
        storedAt[key] = Date()
    }
}
