import Foundation
import Combine

/// Persists tweak injection state across resprings and reboots.
/// After the exploit re-runs, this manager restores trust cache entries,
/// re-injects SpringBoard tweaks, restarts the daemon, and optionally
/// injects PreferenceLoader into Settings.app.
final class TweakPersistence: ObservableObject {
    static let shared = TweakPersistence()

    private let defaults = UserDefaults.standard
    private let stateKey = "TweakPersistence.state"

    struct PersistedState: Codable {
        var trustedPaths: [String]
        var springBoardTweaks: [String]
        var daemonWasRunning: Bool
        var settingsInjected: Bool
        var autoInjectEnabled: Bool
        var lastBootTime: Double
        var lastExploitTime: Double

        static let empty = PersistedState(
            trustedPaths: [], springBoardTweaks: [],
            daemonWasRunning: false, settingsInjected: false,
            autoInjectEnabled: false, lastBootTime: 0, lastExploitTime: 0
        )
    }

    @Published var state: PersistedState
    @Published var restoredCount = 0
    @Published var restoreLog: [String] = []
    @Published var settingsInjectionAvailable = false

    private init() {
        if let data = defaults.data(forKey: stateKey),
           let saved = try? JSONDecoder().decode(PersistedState.self, from: data) {
            state = saved
        } else {
            state = .empty
        }
    }

    // MARK: - Save

    func save() {
        state.lastExploitTime = Date().timeIntervalSince1970
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: stateKey)
        }
    }

    func markTrusted(_ path: String) {
        if !state.trustedPaths.contains(path) {
            state.trustedPaths.append(path)
            save()
        }
    }

    func markSpringBoardTweak(_ path: String) {
        if !state.springBoardTweaks.contains(path) {
            state.springBoardTweaks.append(path)
            save()
        }
    }

    func setDaemonRunning(_ running: Bool) {
        state.daemonWasRunning = running
        save()
    }

    func setAutoInject(_ enabled: Bool) {
        state.autoInjectEnabled = enabled
        save()
    }

    func setSettingsInjected(_ injected: Bool) {
        state.settingsInjected = injected
        save()
    }

    // MARK: - Restore after exploit

    func restoreAfterExploit() {
        guard ExploitManager.shared.isReady else { return }
        guard SafeMode.shared.shouldAllowInjection() else {
            log("Safe Mode active — skipping auto-restore")
            return
        }
        restoreLog = []
        restoredCount = 0

        log("Restoring tweak state...")

        // 1. Re-init trust cache
        let tcResult = tc_init()
        log("Trust cache init: \(tcResult == 0 ? "ok" : "failed (\(tcResult))")")

        // 2. Re-trust all previously trusted dylibs
        var trusted = 0
        for path in state.trustedPaths {
            if FileManager.default.fileExists(atPath: path) {
                var cdhash = tc_cdhash_t()
                if tc_compute_cdhash(path, &cdhash) == 0 {
                    if tc_add_cdhash(&cdhash) == 0 {
                        trusted += 1
                    }
                }
            }
        }
        log("Re-trusted \(trusted)/\(state.trustedPaths.count) dylibs")

        // 3. Init injection subsystem
        let piResult = pi_init()
        log("Injection subsystem: \(piResult == 0 ? "ok" : "failed (\(piResult))")")

        // 4. Re-inject SpringBoard tweaks
        if !state.springBoardTweaks.isEmpty {
            var injected = 0
            for path in state.springBoardTweaks {
                if FileManager.default.fileExists(atPath: path) {
                    if pi_inject_springboard(path) == 0 {
                        injected += 1
                    }
                }
            }
            log("Re-injected \(injected)/\(state.springBoardTweaks.count) SpringBoard tweaks")
            restoredCount = injected
        }

        // 5. Restart daemon if it was running
        if state.daemonWasRunning || state.autoInjectEnabled {
            TweakDaemon.shared.start()
            log("Daemon restarted")
        }

        // 6. Re-inject into Settings.app if previously enabled
        if state.settingsInjected {
            injectIntoSettings()
        }

        save()
        log("Restore complete")
    }

    // MARK: - Settings.app injection

    func injectIntoSettings() {
        guard ExploitManager.shared.isReady else {
            log("Cannot inject Settings: exploit not ready")
            return
        }

        // Find Settings.app PID
        let settingsPID = findProcessPID(name: "Preferences")
        guard settingsPID > 0 else {
            log("Settings.app not running — will inject on next launch")
            settingsInjectionAvailable = false
            return
        }

        // Build the PreferenceLoader injection dylib path
        let prefLoaderPaths = [
            "/var/jb/Library/MobileSubstrate/DynamicLibraries/PreferenceLoader.dylib",
            "/Library/MobileSubstrate/DynamicLibraries/PreferenceLoader.dylib",
            "/var/jb/Library/TweakInject/PreferenceLoader.dylib",
        ]

        for path in prefLoaderPaths {
            if FileManager.default.fileExists(atPath: path) {
                // Trust it
                var cdhash = tc_cdhash_t()
                if tc_compute_cdhash(path, &cdhash) == 0 {
                    _ = tc_add_cdhash(&cdhash)
                }

                let result = pi_inject_dylib(settingsPID, path)
                if result == 0 {
                    log("PreferenceLoader injected into Settings (PID \(settingsPID))")
                    setSettingsInjected(true)
                    settingsInjectionAvailable = true
                    return
                }
            }
        }

        log("PreferenceLoader dylib not found — using built-in preferences view")
        settingsInjectionAvailable = false
    }

    // MARK: - Helpers

    private func findProcessPID(name: String) -> Int32 {
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0]
        var size = 0
        sysctl(&mib, 4, nil, &size, nil, 0)
        let count = size / MemoryLayout<kinfo_proc>.stride
        var procs = [kinfo_proc](repeating: kinfo_proc(), count: count)
        sysctl(&mib, 4, &procs, &size, nil, 0)
        let actualCount = size / MemoryLayout<kinfo_proc>.stride

        for i in 0..<actualCount {
            let proc = procs[i]
            let pname = withUnsafePointer(to: proc.kp_proc.p_comm) { ptr in
                ptr.withMemoryRebound(to: CChar.self, capacity: 16) { String(cString: $0) }
            }
            if pname == name {
                return proc.kp_proc.p_pid
            }
        }
        return -1
    }

    private func log(_ msg: String) {
        let entry = "[\(DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium))] \(msg)"
        restoreLog.append(entry)
        NSLog("[TweakPersistence] %@", msg)
    }
}
