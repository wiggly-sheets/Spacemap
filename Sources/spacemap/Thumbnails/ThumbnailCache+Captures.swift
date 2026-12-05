import Foundation
import AppKit
import Carbon
import Combine
import CoreGraphics
import ScreenCaptureKit

@available(macOS 14.0, *)

extension ThumbnailCache {
    static func composite(
        request: CaptureRequest,
        windowImages: [CGWindowID: CGImage],
        desktopImage: CGImage? = nil
    ) -> CGImage? {
        ThumbnailCompositor.composite(
            request: request,
            windowImages: windowImages,
            desktopImage: desktopImage
        )
    }

    static func captureWindows(
        _ targets: [WindowTarget]
    ) async -> [CGWindowID: CGImage] {
        await withTaskGroup(
            of: (CGWindowID, CGImage?).self,
            returning: [CGWindowID: CGImage].self
        ) { group in
            var iterator = targets.makeIterator()
            for _ in 0..<min(maxConcurrentCaptures, targets.count) {
                guard let target = iterator.next() else { break }
                group.addTask {
                    (
                        target.windowID,
                        await capture(window: target.window, size: target.outputSize)
                    )
                }
            }

            var results: [CGWindowID: CGImage] = [:]
            while let (windowID, image) = await group.next() {
                if let image {
                    results[windowID] = image
                }
                if let target = iterator.next() {
                    group.addTask {
                        (
                            target.windowID,
                            await capture(window: target.window, size: target.outputSize)
                        )
                    }
                }
            }
            return results
        }
    }

    /// Wallpaper capture guarded by one flag so callers can start it early.
/// Desktop pictures rarely change, so one capture serves every preview that
/// asks for the same display at the same size.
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
        if images.count >= 2 { images.removeAll(); storedAt.removeAll() }
        images[key] = image
        storedAt[key] = Date()
    }
}

    static func captureDesktopsIfNeeded(
        requests: [CaptureRequest],
        displays: [SCDisplay],
        windows: [SCWindow],
        include: Bool
    ) async -> [FrameKey: CGImage] {
        guard include else { return [:] }
        return await captureDesktops(requests: requests, displays: displays, windows: windows)
    }

    static func captureDesktops(
        requests: [CaptureRequest],
        displays: [SCDisplay],
        windows: [SCWindow]
    ) async -> [FrameKey: CGImage] {
        var seen = Set<FrameKey>()
        let jobs: [(FrameKey, SCDisplay, CGSize)] = requests.compactMap { request in
            guard seen.insert(FrameKey(request.displayFrame)).inserted,
                  let display = displays.first(where: { $0.frame == request.displayFrame }) else {
                return nil
            }
            return (FrameKey(request.displayFrame), display, request.outputSize)
        }
        var results: [FrameKey: CGImage] = [:]
        var pending: [(FrameKey, SCDisplay, CGSize)] = []
        for job in jobs {
            let key = DesktopCaptureCache.shared.key(for: job.0, size: job.2)
            if let cached = await DesktopCaptureCache.shared.image(for: key) {
                results[job.0] = cached
            } else {
                pending.append(job)
            }
        }
        guard !pending.isEmpty else { return results }
        await withTaskGroup(
            of: (FrameKey, CGSize, CGImage?).self,
            returning: Void.self
        ) { group in
            for job in pending {
                group.addTask {
                    (
                        job.0,
                        job.2,
                        await captureDesktop(
                            display: job.1,
                            size: job.2,
                            excluding: windows
                        )
                    )
                }
            }
            for await (frame, size, image) in group {
                guard let image else { continue }
                results[frame] = image
                let key = DesktopCaptureCache.shared.key(for: frame, size: size)
                await DesktopCaptureCache.shared.store(image, for: key)
            }
        }
        return results
    }

    static func captureDesktop(
        display: SCDisplay,
        size: CGSize,
        excluding windows: [SCWindow]
    ) async -> CGImage? {
        do {
            let filter = SCContentFilter(display: display, excludingWindows: windows)
            let config = SCStreamConfiguration()
            config.width = max(1, Int(size.width.rounded(.up)))
            config.height = max(1, Int(size.height.rounded(.up)))
            config.showsCursor = false
            config.shouldBeOpaque = true
            return try await SCScreenshotManager.captureImage(
                contentFilter: filter,
                configuration: config
            )
        } catch {
            NSLog(
                "spacemap/ThumbnailCache: desktop capture error: " +
                error.localizedDescription
            )
            return nil
        }
    }

    static func capture(window: SCWindow, size: CGSize) async -> CGImage? {
        do {
            let filter = SCContentFilter(desktopIndependentWindow: window)
            let config = SCStreamConfiguration()
            config.width = max(1, Int(size.width.rounded(.up)))
            config.height = max(1, Int(size.height.rounded(.up)))
            config.showsCursor = false
            config.ignoreShadowsSingleWindow = true
            config.shouldBeOpaque = false
            return try await SCScreenshotManager.captureImage(
                contentFilter: filter,
                configuration: config
            )
        } catch {
            if let legacy = Self.legacyWindowImage(windowID: window.windowID) {
                NSLog(
                    "spacemap/ThumbnailCache: window \(window.windowID) captured from another space"
                )
                return legacy
            }
            NSLog(
                "spacemap/ThumbnailCache: window \(window.windowID) capture error: " +
                error.localizedDescription
            )
            return nil
        }
    }
}
