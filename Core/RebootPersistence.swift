import Foundation
import Combine

final class RebootPersistence: ObservableObject {
    static let shared = RebootPersistence()

    private let defaults = UserDefaults.standard
    private let wasJailbrokenKey = "RebootPersistence.wasJailbroken"
    private let lastExploitUptimeKey = "RebootPersistence.lastExploitUptime"
    private let autoRejailbreakKey = "RebootPersistence.autoRejailbreak"

    @Published var didReboot = false
    @Published var autoRejailbreakEnabled = true
    @Published var isRejailbreaking = false

    var wasJailbrokenBeforeReboot: Bool {
        defaults.bool(forKey: wasJailbrokenKey)
    }

    private init() {
        autoRejailbreakEnabled = defaults.object(forKey: autoRejailbreakKey) as? Bool ?? true
        detectReboot()
    }

    func markJailbroken() {
        defaults.set(true, forKey: wasJailbrokenKey)
        defaults.set(systemUptime(), forKey: lastExploitUptimeKey)
    }

    func markUnjailbroken() {
        defaults.set(false, forKey: wasJailbrokenKey)
    }

    func setAutoRejailbreak(_ enabled: Bool) {
        autoRejailbreakEnabled = enabled
        defaults.set(enabled, forKey: autoRejailbreakKey)
    }

    private func detectReboot() {
        let lastUptime = defaults.double(forKey: lastExploitUptimeKey)
        let currentUptime = systemUptime()

        if wasJailbrokenBeforeReboot && currentUptime < lastUptime {
            didReboot = true
        }

        if wasJailbrokenBeforeReboot && !JailbreakManager.shared.isJailbroken {
            didReboot = true
        }
    }

    private func systemUptime() -> Double {
        var boottime = timeval()
        var size = MemoryLayout<timeval>.size
        var mib: [Int32] = [CTL_KERN, KERN_BOOTTIME]
        if sysctl(&mib, 2, &boottime, &size, nil, 0) == 0 {
            return Double(boottime.tv_sec)
        }
        return ProcessInfo.processInfo.systemUptime
    }

    func shouldAutoRejailbreak() -> Bool {
        return didReboot && wasJailbrokenBeforeReboot && autoRejailbreakEnabled
    }

    func rejailbreak() {
        guard !isRejailbreaking else { return }
        isRejailbreaking = true

        JailbreakManager.shared.appendLog("Reboot detected — auto-rejailbreaking...")
        JailbreakManager.shared.jailbreak()

        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            self?.isRejailbreaking = false
        }
    }
}
