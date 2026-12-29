import Foundation
import UIKit

/// Substrate-style Safe Mode: detects repeated SpringBoard crashes and
/// disables all tweak injection until the user manually exits safe mode.
/// The daemon checks a crash counter before injecting; if SpringBoard
/// crashed too many times in a short window, safe mode activates.
final class SafeMode: ObservableObject {
    static let shared = SafeMode()

    private let defaults = UserDefaults.standard
    private let crashTimesKey = "SafeMode.crashTimes"
    private let safeKey = "SafeMode.active"
    private let maxCrashes = 3
    private let windowSeconds: TimeInterval = 120

    @Published var isActive: Bool {
        didSet { defaults.set(isActive, forKey: safeKey) }
    }
    @Published var crashCount: Int = 0

    private init() {
        isActive = defaults.bool(forKey: safeKey)
        crashCount = (defaults.array(forKey: crashTimesKey) as? [Double])?.count ?? 0
    }

    /// Call when SpringBoard process disappears (crash/respring detected).
    /// If it crashed too many times within the window, activate safe mode.
    func recordSpringBoardCrash() {
        var times = (defaults.array(forKey: crashTimesKey) as? [Double]) ?? []
        let now = Date().timeIntervalSince1970
        times.append(now)

        // Keep only crashes within the window
        times = times.filter { now - $0 < windowSeconds }
        defaults.set(times, forKey: crashTimesKey)
        crashCount = times.count

        NSLog("[SafeMode] SpringBoard crash #%d in last %.0fs", times.count, windowSeconds)

        if times.count >= maxCrashes {
            activate()
        }
    }

    /// Call after a successful SpringBoard injection (it stayed alive).
    /// Clears the crash counter.
    func recordSuccessfulBoot() {
        defaults.set([Double](), forKey: crashTimesKey)
        crashCount = 0
    }

    func activate() {
        guard !isActive else { return }
        isActive = true
        NSLog("[SafeMode] ACTIVATED — all tweak injection disabled")

        DispatchQueue.main.async {
            self.showSafeModeAlert()
        }
    }

    func deactivate() {
        isActive = false
        defaults.set([Double](), forKey: crashTimesKey)
        crashCount = 0
        NSLog("[SafeMode] Deactivated by user")
    }

    /// Returns true if injection should proceed (safe mode is off)
    func shouldAllowInjection() -> Bool {
        return !isActive
    }

    private func showSafeModeAlert() {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root = scene.windows.first?.rootViewController else { return }

        var presenter = root
        while let presented = presenter.presentedViewController {
            presenter = presented
        }

        let alert = UIAlertController(
            title: "Safe Mode Active",
            message: "SpringBoard crashed \(maxCrashes) times in \(Int(windowSeconds))s. All tweak injection has been disabled to prevent a crash loop.\n\nOpen Tweak Settings to identify and disable the problematic tweak, then exit Safe Mode.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Stay in Safe Mode", style: .cancel))
        alert.addAction(UIAlertAction(title: "Exit Safe Mode", style: .destructive) { _ in
            self.deactivate()
        })
        presenter.present(alert, animated: true)
    }
}
