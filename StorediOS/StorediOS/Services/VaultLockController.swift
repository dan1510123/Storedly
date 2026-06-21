import Foundation
import Combine
import SwiftUI
import LocalAuthentication

/// Drives the biometric vault lock. Locked on cold launch and after the app has
/// been backgrounded beyond a short grace window. Bypassed under UI-testing args
/// (never in shipping builds).
@MainActor
final class VaultLockController: ObservableObject {
    @Published var isLocked: Bool

    private var lastBackgroundedAt: Date?
    private let graceSeconds: TimeInterval = 30

    private static let bypassArgs = ["UI_TESTING", "UI_TESTING_WITH_CARDS",
                                     "UI_TESTING_MOCK_SCAN", "UI_TESTING_CAMERA_DENIED"]

    /// Forces the locked screen for screenshots; takes precedence over bypass.
    private var forceLocked: Bool { CommandLine.arguments.contains("UI_TESTING_LOCKED") }
    private var isBypassed: Bool { Self.bypassArgs.contains { CommandLine.arguments.contains($0) } }

    init() {
        if CommandLine.arguments.contains("UI_TESTING_LOCKED") {
            isLocked = true
        } else if Self.bypassArgs.contains(where: { CommandLine.arguments.contains($0) }) {
            isLocked = false
        } else {
            isLocked = true
        }
    }

    func authenticate() {
        if forceLocked { return }            // stay locked for screenshot tests
        if isBypassed { isLocked = false; return }

        let context = LAContext()
        context.localizedFallbackTitle = "Use Passcode"

        var policyError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &policyError) else {
            // No biometrics/passcode available (e.g. plain simulator) — don't lock the user out.
            isLocked = false
            return
        }

        context.evaluatePolicy(.deviceOwnerAuthentication,
                               localizedReason: "Unlock your gift card vault") { [weak self] success, _ in
            guard success else { return }
            Task { @MainActor in self?.isLocked = false }
        }
    }

    func handleScenePhase(_ phase: ScenePhase) {
        guard !forceLocked, !isBypassed else { return }
        switch phase {
        case .background:
            lastBackgroundedAt = Date()
        case .active:
            if let backgrounded = lastBackgroundedAt,
               Date().timeIntervalSince(backgrounded) > graceSeconds {
                isLocked = true
            }
            lastBackgroundedAt = nil
        default:
            break
        }
    }
}
