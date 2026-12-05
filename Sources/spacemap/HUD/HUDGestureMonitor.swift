import AppKit
import CoreGraphics

/// Turns a stream of horizontal scroll deltas into discrete swipes. Pure so
/// the threshold and reset behaviour can be tested without an event tap.
struct HUDScrollSwipe {
    var triggerDistance: CGFloat = 55
    var resetInterval: TimeInterval = 0.25
    private(set) var travelled: CGFloat = 0
    private var lastEventTime: TimeInterval = 0

    /// Feeds one horizontal delta and returns +1 or -1 once the accumulated
    /// distance crosses the threshold. A pause or a reversal starts over.
    mutating func feed(delta: CGFloat, at time: TimeInterval) -> Int? {
        if time - lastEventTime > resetInterval { travelled = 0 }
        lastEventTime = time
        if travelled != 0, (travelled > 0) != (delta > 0) {
            travelled = delta
        } else {
            travelled += delta
        }
        guard abs(travelled) >= triggerDistance else { return nil }
        let direction = travelled > 0 ? 1 : -1
        travelled = 0
        return direction
    }

    mutating func reset() {
        travelled = 0
        lastEventTime = 0
    }
}

/// Session-wide scroll listener, so a swipe can open the HUD and a horizontal
/// scroll over the open HUD can step spaces. Listen-only: scrolling keeps
/// reaching every other app untouched.
final class HUDGestureMonitor {
    var isLaunchEnabled = false
    var launchModifier: WindowDropFocusModifier = .option
    var onLaunch: (() -> Void)?
    /// +1 steps forward, -1 back.
    var onStep: ((Int) -> Void)?
    /// +1 steps down a row, -1 up.
    var onStepRow: ((Int) -> Void)?
    var isHUDVisible: () -> Bool = { false }
    var isPointInHUD: (CGPoint) -> Bool = { _ in false }
    /// Flip the direction for people who prefer the opposite mapping.
    var isInverted = false
    /// How far a swipe must travel before it counts.
    var sensitivity: HUDGestureSensitivity = .medium {
        didSet { applySensitivity() }
    }

    /// Sign of the fingers' motion. The system's natural-scrolling setting
    /// inverts raw deltas; undo that so a swipe right always steps right.
    static func fingerDelta(
        _ delta: CGFloat,
        invertedFromDevice: Bool,
        invert: Bool
    ) -> CGFloat {
        var value = delta
        if invertedFromDevice { value = -value }
        return invert ? -value : value
    }

    private let eventTapHost: EventTapHost
    private var hudSwipe = HUDScrollSwipe()
    private var hudRowSwipe = HUDScrollSwipe()

    private func applySensitivity() {
        hudSwipe.triggerDistance = sensitivity.triggerDistance
        hudRowSwipe.triggerDistance = sensitivity.triggerDistance
        launchSwipe.triggerDistance = sensitivity.triggerDistance
    }
    private var launchSwipe = HUDScrollSwipe()
    private var launchCooldownUntil: TimeInterval = 0

    init(tapFactory: @escaping EventTapFactory = defaultEventTapFactory) {
        eventTapHost = EventTapHost(logName: "spacemap/HUDGesture", tapFactory: tapFactory)
    }

    deinit {
        stop()
    }

    func start() {
        reconcile()
        eventTapHost.startHealthTimer { [weak self] in self?.reconcile() }
    }

    func stop() {
        eventTapHost.stopHealthTimer()
        eventTapHost.tearDown()
    }

    private func reconcile() {
        guard AXIsProcessTrusted() else {
            eventTapHost.tearDown()
            return
        }
        eventTapHost.reconcile(consumer: self)
    }

    private func handle(_ event: CGEvent) {
        guard let nsEvent = NSEvent(cgEvent: event) else { return }
        // Momentum would count a single flick twice.
        guard nsEvent.momentumPhase == [] else { return }
        let deltaX = Self.fingerDelta(
            nsEvent.scrollingDeltaX,
            invertedFromDevice: nsEvent.isDirectionInvertedFromDevice,
            invert: isInverted
        )
        let deltaY = Self.fingerDelta(
            nsEvent.scrollingDeltaY,
            invertedFromDevice: nsEvent.isDirectionInvertedFromDevice,
            invert: isInverted
        )
        let now = ProcessInfo.processInfo.systemUptime

        if isHUDVisible(), isPointInHUD(NSEvent.mouseLocation) {
            if abs(deltaX) >= abs(deltaY) {
                hudRowSwipe.reset()
                if let direction = hudSwipe.feed(delta: deltaX, at: now) {
                    onStep?(direction)
                }
            } else {
                hudSwipe.reset()
                if let direction = hudRowSwipe.feed(delta: deltaY, at: now) {
                    onStepRow?(direction)
                }
            }
            return
        }
        hudSwipe.reset()
        hudRowSwipe.reset()

        // Launch is a horizontal swipe only; a vertical flick must not open it.
        guard abs(deltaX) > abs(deltaY) else { return }

        guard isLaunchEnabled,
              now >= launchCooldownUntil,
              event.flags.contains(launchModifier.eventFlag) else {
            launchSwipe.reset()
            return
        }
        guard launchSwipe.feed(delta: deltaX, at: now) != nil else { return }
        launchCooldownUntil = now + 0.6
        onLaunch?()
    }
}

extension HUDGestureMonitor: EventTapConsumer {
    static let scrollTapMask = CGEventMask(1 << CGEventType.scrollWheel.rawValue)

    var eventTapMask: CGEventMask { Self.scrollTapMask }
    var eventTapPlacement: EventTapPlacement { .main }
    var isEventTapListenOnly: Bool { true }

    func handleTapEvent(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .scrollWheel {
            handle(event)
        }
        return Unmanaged.passUnretained(event)
    }
}
