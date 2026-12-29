import Foundation

/// TweakDaemon — monitors process launches and auto-injects matching tweaks.
/// Uses kernel R/W to watch the proc list for new processes,
/// then injects matching tweaks via TweakFilter + TweakInjector.
final class TweakDaemon: ObservableObject {
    static let shared = TweakDaemon()

    @Published var isRunning = false
    @Published var injectedCount = 0
    @Published var failedCount = 0
    @Published var lastInjection = ""
    @Published var watchedProcesses: [WatchedProcess] = []
    @Published var autoInjectEnabled = false

    struct WatchedProcess: Identifiable {
        let id: Int32
        let name: String
        let bundleID: String?
        var tweaksInjected: [String]
        var timestamp: Date
    }

    private var timer: Timer?
    private var knownPIDs: Set<Int32> = []
    private var cachedFilters: [TweakFilterEntry] = []

    // MARK: – Start/Stop

    func start() {
        guard SafeMode.shared.shouldAllowInjection() else {
            NSLog("[TweakDaemon] Safe Mode active — not starting")
            return
        }
        guard !isRunning, ExploitManager.shared.isReady else { return }
        isRunning = true

        // Load all tweak filters
        cachedFilters = (TweakFilter.loadAllFilters() as? [TweakFilterEntry]) ?? []

        // Snapshot current PIDs so we don't re-inject into everything
        knownPIDs = Set(currentPIDs())

        // Poll every 2 seconds for new processes
        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            self?.checkForNewProcesses()
        }

        NSLog("[TweakDaemon] Started — watching %d filters, %d known PIDs",
              cachedFilters.count, knownPIDs.count)
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isRunning = false
        NSLog("[TweakDaemon] Stopped")
    }

    func reloadFilters() {
        cachedFilters = (TweakFilter.loadAllFilters() as? [TweakFilterEntry]) ?? []
        NSLog("[TweakDaemon] Reloaded %d filters", cachedFilters.count)
    }

    // MARK: – Process monitoring

    private func checkForNewProcesses() {
        let current = Set(currentPIDs())
        let newPIDs = current.subtracting(knownPIDs)

        for pid in newPIDs {
            if let info = processInfo(pid: pid) {
                injectTweaks(into: pid, bundleID: info.bundleID, execName: info.execName)
            }
        }

        // Also track disappeared PIDs
        knownPIDs = current
    }

    private func injectTweaks(into pid: Int32, bundleID: String?, execName: String) {
        let matching = cachedFilters.filter { entry in
            TweakFilter.shouldLoadTweak(entry, forBundleID: bundleID ?? "", executableName: execName)
        }

        guard !matching.isEmpty else { return }

        var injectedNames: [String] = []

        for entry in matching {
            guard let path = entry.dylibPath, !path.isEmpty else { continue }

            // Use the C injection API
            let result = pi_inject_dylib(pid, path)
            if result == 0 {
                injectedNames.append(entry.name ?? (path as NSString).lastPathComponent)
                DispatchQueue.main.async {
                    self.injectedCount += 1
                    self.lastInjection = "\(entry.name ?? "?") → \(execName) (\(pid))"
                }
            } else {
                DispatchQueue.main.async { self.failedCount += 1 }
                NSLog("[TweakDaemon] Failed to inject %@ into %@ (%d): %s",
                      entry.name ?? "?", execName, pid, pi_last_error())
            }
        }

        if !injectedNames.isEmpty {
            let process = WatchedProcess(
                id: pid, name: execName, bundleID: bundleID,
                tweaksInjected: injectedNames, timestamp: Date()
            )
            DispatchQueue.main.async {
                self.watchedProcesses.insert(process, at: 0)
                if self.watchedProcesses.count > 100 {
                    self.watchedProcesses = Array(self.watchedProcesses.prefix(100))
                }
            }
        }
    }

    // MARK: – Process list via sysctl

    private func currentPIDs() -> [Int32] {
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0]
        var size = 0
        sysctl(&mib, 4, nil, &size, nil, 0)
        let count = size / MemoryLayout<kinfo_proc>.stride
        var procs = [kinfo_proc](repeating: kinfo_proc(), count: count)
        sysctl(&mib, 4, &procs, &size, nil, 0)
        let actualCount = size / MemoryLayout<kinfo_proc>.stride
        return procs.prefix(actualCount).map { $0.kp_proc.p_pid }
    }

    private struct ProcInfo {
        let bundleID: String?
        let execName: String
    }

    private func processInfo(pid: Int32) -> ProcInfo? {
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
        var size = MemoryLayout<kinfo_proc>.stride
        var info = kinfo_proc()
        guard sysctl(&mib, 4, &info, &size, nil, 0) == 0 else { return nil }

        let execName = withUnsafePointer(to: info.kp_proc.p_comm) { ptr in
            ptr.withMemoryRebound(to: CChar.self, capacity: 16) {
                String(cString: $0)
            }
        }

        // Resolve bundle ID from process name
        let bundleID = resolveBundleID(execName: execName, pid: pid)
        return ProcInfo(bundleID: bundleID, execName: execName)
    }

    private func resolveBundleID(execName: String, pid: Int32) -> String? {
        // Well-known system processes
        switch execName {
        case "SpringBoard": return "com.apple.springboard"
        case "MobileSafari": return "com.apple.mobilesafari"
        case "MobileMail": return "com.apple.mobilemail"
        case "MobilePhone": return "com.apple.mobilephone"
        case "MobileSlideShow": return "com.apple.mobileslideshow"
        case "Music": return "com.apple.Music"
        default: break
        }

        // Try to read the bundle ID from the process's container
        // via the kernel proc struct's textvp
        if let proc = Optional(pi_find_proc(pid)), proc != 0 {
            let textvp = ds_kread64(proc + UInt64(off_proc_p_textvp))
            if ds_isvalid(textvp) {
                // Read v_name from the vnode for the executable path
                let namePtr = ds_kread64(textvp + UInt64(off_vnode_v_name))
                if ds_isvalid(namePtr) {
                    var buf = [CChar](repeating: 0, count: 256)
                    ds_kreadbuf(namePtr, &buf, 255)
                    let pathName = String(cString: buf)
                    // Extract bundle ID from path like /var/containers/Bundle/.../App.app/executable
                    if let range = pathName.range(of: "\\.app/", options: .regularExpression) {
                        let appDir = String(pathName[..<range.lowerBound])
                        if let infoPath = Optional(appDir + ".app/Info.plist"),
                           let infoData = SandboxEscape.shared.readFile(at: infoPath),
                           let plist = try? PropertyListSerialization.propertyList(from: infoData, format: nil) as? [String: Any] {
                            return plist["CFBundleIdentifier"] as? String
                        }
                    }
                }
            }
        }

        return nil
    }
}
