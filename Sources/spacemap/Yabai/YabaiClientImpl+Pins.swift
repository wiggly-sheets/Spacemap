import Foundation

extension YabaiClientImpl {
    func syncSpacePins(_ pins: [String: Int]) {
        focusQueue.async { [weak self] in
            guard let self, self.yabaiIsExecutable else { return }
            for label in self.pinRuleLabels() {
                self.runIgnoringFailure(["-m", "rule", "--remove", label], "removePinRule(\(label))")
            }
            for rule in SpacePinRules.rules(for: pins) {
                self.runIgnoringFailure(rule.arguments, "addPinRule(\(rule.app))")
            }
        }
    }

    /// Labels of the rules Spacemap added, so a config change never leaves a
    /// stale pin behind.
    private func pinRuleLabels() -> [String] {
        guard let output = try? shell([yabaiPath, "-m", "rule", "--list"]),
              let data = output.data(using: .utf8),
              let rules = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return []
        }
        return rules.compactMap { $0["label"] as? String }
            .filter { $0.hasPrefix(SpacePinRules.labelPrefix) }
    }
}
