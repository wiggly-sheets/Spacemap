import SwiftUI
import Combine

/// What the HUD shows for a typed space number. `exists` drives the styling;
/// one value at a time replaces the previous one, so rapid key presses never
/// stack overlays.
struct HUDNumberFeedback: Equatable {
    let number: Int
    let exists: Bool
}

/// What the HUD shows for typed letters. `matches` is false when no space name
/// matches the prefix, so the overlay can mark the miss like a missing space
/// number.
struct HUDTypedFeedback: Equatable {
    let text: String
    let matches: Bool
    /// Ranked rows for window search, best first. Empty for a plain prefix.
    var lines: [String] = []
}

/// Small observable so a key press repaints only the number overlay. The grid
/// body is not re-rendered, and no state fetch is needed to show a digit.
final class HUDNumberState: ObservableObject {
    @Published private(set) var feedback: HUDNumberFeedback?
    /// Typed letters for a fuzzy space-name jump. Shares this observable so the
    /// one overlay host repaints without a grid render.
    @Published private(set) var typedText: HUDTypedFeedback?
    /// Spaces still matching the typed number or letters. Nil means no entry
    /// is active, so every cell draws at full strength.
    @Published private(set) var matchingSpaces: Set<Int>?
    private var clearWork: DispatchWorkItem?

    /// Shows `feedback`, or clears when nil. Invalid numbers can ask for a
    /// short hold so the user sees the miss before it disappears. One typed
    /// readout at a time: a digit also ends a held letter readout.
    func update(_ feedback: HUDNumberFeedback?, clearAfter delay: TimeInterval? = nil) {
        clearWork?.cancel()
        clearWork = nil
        self.feedback = feedback
        if feedback != nil { typedText = nil }
        guard feedback != nil, let delay else { return }
        let work = DispatchWorkItem { [weak self] in self?.feedback = nil }
        clearWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    /// Dims every space that is not a live match. An empty match set means
    /// nothing matched, so the grid stays at full strength.
    func updateMatchingSpaces(_ spaces: Set<Int>?) {
        let value = spaces?.isEmpty == true ? nil : spaces
        if value != matchingSpaces { matchingSpaces = value }
    }

    /// Shows typed letters, or clears when nil. Holds are scheduled by the
    /// caller, exactly like number entry. A letter also ends a held digit.
    func updateTypedText(_ feedback: HUDTypedFeedback?) {
        if feedback != nil {
            clearWork?.cancel()
            clearWork = nil
            self.feedback = nil
        }
        typedText = feedback
    }
}

/// Large typed-number readout. Exists draws in the theme text colour; a space
/// that does not exist draws in the drop-target colour with a strike so the
/// miss is obvious. Typed letters for a fuzzy jump reuse this overlay as the
/// compact card the window search draws, so a resolved jump reads as one more
/// search row instead of a headline over the grid.
struct HUDNumberOverlay: View {
    @ObservedObject var state: HUDNumberState
    let theme: AppTheme
    var fontName: String = ""
    var overrideColor: Color? = nil

    private var baseColor: Color { overrideColor ?? Color(hex: theme.text) }
    private var missColor: Color { Color(hex: theme.dropTarget) }

    var body: some View {
        if let typed = state.typedText {
            VStack(alignment: .leading, spacing: 2) {
                if typed.lines.isEmpty {
                    Text(typed.text)
                        .foregroundStyle(typed.matches ? baseColor : missColor)
                        .strikethrough(!typed.matches, color: missColor)
                        .lineLimit(1)
                } else {
                    ForEach(Array(typed.lines.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .lineLimit(1)
                    }
                }
            }
            .font(.system(size: 13, design: .monospaced))
            .foregroundStyle(baseColor)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .allowsHitTesting(false)
        } else if let feedback = state.feedback {
            Text("\(feedback.number)")
                .font(HUDFont.font(name: fontName, size: 96, weight: .bold))
                .foregroundStyle((feedback.exists ? baseColor : missColor).opacity(feedback.exists ? 0.9 : 0.8))
                .strikethrough(!feedback.exists, color: missColor)
                .padding(.horizontal, 20)
                .padding(.vertical, 4)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .allowsHitTesting(false)
        }
    }
}

/// One short message about a completed hotkey action. A new message replaces
/// the old one; the timer is cancelled so two actions never fight.
final class HUDNoticeState: ObservableObject {
    @Published private(set) var text: String?
    private var clearWork: DispatchWorkItem?

    func show(_ text: String, clearAfter delay: TimeInterval = 0.9) {
        clearWork?.cancel()
        self.text = text
        let work = DispatchWorkItem { [weak self] in self?.text = nil }
        clearWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }
}

/// Bottom-centred action message, small enough not to cover the cells.
struct HUDNoticeOverlay: View {
    @ObservedObject var state: HUDNoticeState
    let theme: AppTheme
    var fontName: String = ""
    var overrideColor: Color? = nil

    var body: some View {
        if let text = state.text {
            Text(text)
                .font(HUDFont.font(name: fontName, size: 20, weight: .semibold))
                .foregroundStyle((overrideColor ?? Color(hex: theme.text)).opacity(0.9))
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .allowsHitTesting(false)
        }
    }
}
