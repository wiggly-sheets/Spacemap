import AppKit
import CoreGraphics

extension HUDInput {
    /// Polls trust independently of HUD visibility. The event tap outlives a
    /// hidden HUD, and the visibility-gated poll cannot notice a revocation
    /// while it is hidden, so the tap would keep its cached permission until
    /// the next presentation. Runs on the main run loop at one second.
    func startTrustWatchdog() {
        eventTapHost.startHealthTimer { [weak self] in
            self?.probeTrustWhileHidden()
        }
    }

    func probeTrustWhileHidden() {
        let provider = accessibilityUsabilityProvider
        PermissionProbe.shared.check(provider: provider) { [weak self] trusted in
            guard let self else { return }
            self.accessibilityVerifiedUnavailable = !trusted
            guard trusted != self.cachedAccessibilityTrusted else {
                // Untrusted but still cached true? The tap must go regardless.
                if !trusted, self.eventTapHost.isEventTapInstalled {
                    self.handleAccessibilityState(isTrusted: false)
                }
                return
            }
            self.handleAccessibilityState(isTrusted: trusted)
        }
    }

    func stopTrustWatchdog() {
        eventTapHost.stopHealthTimer()
    }

    /// Poll-driven reconciliation. Skip the never-trusted startup state so a
    /// user who has not granted Accessibility is not told capture was revoked
    /// (which would hide a mouse-usable HUD). Once trusted, any transition in
    /// either direction is applied.
    func reconcileAccessibilityFromPoll() {
        guard cachedAccessibilityTrusted || eventTapHost.isEventTapInstalled else { return }
        PermissionProbe.shared.check(provider: accessibilityUsabilityProvider) { [weak self] trustedNow in
            guard let self,
                  trustedNow || self.cachedAccessibilityTrusted || self.eventTapHost.isEventTapInstalled else {
                return
            }
            self.accessibilityVerifiedUnavailable = !trustedNow
            self.handleAccessibilityState(isTrusted: trustedNow)
        }
    }

    /// Rare path: the system disabled the tap (timeout/user input). Re-check
    /// trust instead of blindly re-enabling, so a revocation disables capture
    /// and notifies the owner; a re-grant re-installs via reconciliation.
    func handleDisabledKeyboardTap(reason: CGEventType = .tapDisabledByTimeout) {
        let hadTap = eventTapHost.isEventTapInstalled
        let userDisabled = reason == .tapDisabledByUserInput
        // A tap the system disabled on behalf of the user is suspect. Drop it
        // before asking TCC, so no key waits on the probe.
        if userDisabled {
            stopSettingsKeyMonitor()
        }
        PermissionProbe.shared.check(provider: accessibilityUsabilityProvider) { [weak self] trusted in
            guard let self else { return }
            self.accessibilityVerifiedUnavailable = !trusted
            guard trusted else {
                if userDisabled, hadTap {
                    // The system already blocked this capture, and trust cannot
                    // be verified. Dropping the tap is not enough: a revoked
                    // TCC entry can stay registered with WindowServer, so
                    // replace the process.
                    self.cachedAccessibilityTrusted = false
                    self.releaseKeyboardCapture(hadTap: true, replaceProcess: true)
                } else {
                    self.handleAccessibilityState(isTrusted: false)
                }
                return
            }
            self.handleAccessibilityState(isTrusted: true)
        }
    }

    func handleAccessibilityState(isTrusted: Bool) {
        cachedAccessibilityTrusted = isTrusted
        guard isTrusted else {
            accessibilityVerifiedUnavailable = true
            // A stalled probe reports false so capture can be released; that is
            // not proof of revocation, so it must not replace the process.
            releaseKeyboardCapture(
                hadTap: eventTapHost.isEventTapInstalled,
                replaceProcess: !PermissionProbe.shared.isStalled
            )
            return
        }

        accessibilityVerifiedUnavailable = false
        didNotifyAccessibilityRevocation = false
        eventTapHost.reconcile(consumer: self)
    }

    private func releaseKeyboardCapture(hadTap: Bool, replaceProcess: Bool) {
        if hadTap {
            NSLog("spacemap/HUDInput: Accessibility revoked; releasing keyboard capture")
            stopSettingsKeyMonitor()
            // A revoked TCC entry can leave the WindowServer-side tap
            // registered even after invalidation. Replacing the process is
            // the only reliable release.
            if replaceProcess {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [relaunch] in
                    relaunch()
                }
            }
        }
        if isVisible, replaceProcess, !didNotifyAccessibilityRevocation {
            didNotifyAccessibilityRevocation = true
            onAccessibilityRevoked?()
        }
    }
}
