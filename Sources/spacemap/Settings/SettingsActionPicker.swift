import SwiftUI

/// One list for the HUD and the glyph strip so the two cannot drift.
struct SpaceActionPicker: View {
    let label: String
    @Binding var selection: GlyphStripAction
    var actions: [GlyphStripAction] = SpaceActionPicker.allActions

    static let hudActions: [GlyphStripAction] = [
        .none, .focusSpace, .destroySpace, .moveWindowHere,
        .mergeWindows, .toggleFullscreen, .floatWindow, .balanceWindows
    ]
    static let allActions: [GlyphStripAction] = hudActions + [.previewSpace]

    var body: some View {
        Picker(label, selection: $selection) {
            ForEach(actions, id: \.self) { action in
                Text(Self.title(for: action)).tag(action)
            }
        }
        .onChange(of: selection) { _, action in
            if action == .previewSpace, SystemPermissions.needsScreenRecordingRequest() {
                SystemPermissions.requestScreenRecordingOrOpenSettings()
            }
        }
    }

    static func title(for action: GlyphStripAction) -> String {
        switch action {
        case .none: "None"
        case .focusSpace: "Focus Space"
        case .destroySpace: "Destroy Space"
        case .moveWindowHere: "Move Focused Window Here"
        case .mergeWindows: "Merge Windows"
        case .toggleFullscreen: "Toggle Fullscreen"
        case .floatWindow: "Float Window"
        case .balanceWindows: "Balance Windows"
        case .previewSpace: "Preview Space"
        }
    }
}
