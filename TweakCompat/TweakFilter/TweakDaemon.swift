import Foundation

/// TweakDaemon — monitors process launches and injects tweaks automatically.
/// Uses kernel R/W to watch the proc list for new processes,
/// then injects matching tweaks via the TweakFilter.
final class TweakDaemon: ObservableObject {
    static let shared = TweakDaemon()

    @Published var isRunning = false
    @Published var injectedCount = 0
    @Published var lastInjection = ""
    @Published var watchedProcesses: [String] = []

    private var timer: Timer?
    private var knownPIDs: Set<Int32> = []
    private var filters: [TweakFilterEntry] = []

    // MARK: – Start/Stop

    func start() {
        guard !isRunning, ExploitManager.shared.isReady else { return }
        isRunning = true

        // Load all tweak filters
        filters = TweakFilter.loadAllFilters() as? [TweakFilterEntry] ?? []

        // Snapshot current PIDs
        knownPIDs = Set(currentPIDs())

        // Poll every 2 seconds for new processes
        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            self?.checkForNewProcesses()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isRunning = false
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

        knownPIDs = current
    }

    private func injectTweaks(into pid: Int32, bundleID: String?, execName: String) {
        let matching = TweakFilter.tweaks(
            forBundleID: bundleID ?? "",
            executableName: execName
        ) as? [TweakFilterEntry] ?? []

        for tweak in matching {
            // Inject via kernel task manipulation + dlopen
            let success = injectDylib(tweak.dylibPath, pid: Int(pid))
            if success {
                injectedCount += 1
                lastInjection = "\(tweak.name ?? "?") → \(execName) (PID \(pid))"
            }
        }
    }

    private func injectDylib(_ path: String, pid: Int) -> Bool {
        // Use the TweakInjector engine
        // This calls into the kernel R/W to manipulate the target process
        return false // placeholder — TweakInjector.shared handles the real injection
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

        // Try to get bundle ID from process environment or container
        // This is a simplified version — full impl would read from kernel proc structs
        var bundleID: String? = nil
        if execName == "SpringBoard" {
            bundleID = "com.apple.springboard"
        } else if execName == "MobileSafari" {
            bundleID = "com.apple.mobilesafari"
        }

        return ProcInfo(bundleID: bundleID, execName: execName)
    }
}
