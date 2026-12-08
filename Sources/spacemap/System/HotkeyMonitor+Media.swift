import Cocoa

extension HotkeyMonitor {
    static func mediaKeyDecision(
        eventHotkey: HotkeyConfig,
        targetKey: HotkeyKey,
        targetModifiers: CGEventFlags
    ) -> KeyEventDecision {
        guard case .mediaKey = eventHotkey.key, case .mediaKey = targetKey else {
            return .passThrough
        }
        guard eventHotkey.key == targetKey, eventHotkey.modifiers == targetModifiers else {
            return .passThrough
        }
        return KeyEventDecision(shouldConsume: true, shouldTrigger: true)
    }

    static func mediaKeyHotkey(from event: CGEvent) -> HotkeyConfig? {
        guard let nsEvent = NSEvent(cgEvent: event) else { return nil }
        return Hotkey.parseHotkeyFromMediaKeyEvent(nsEvent)
    }
}
