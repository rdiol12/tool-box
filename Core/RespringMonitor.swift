import Foundation

/// Monitors for SpringBoard process death/restart via polling.
/// When a respring is detected:
///   - If SafeMode is active, skip injection
///   - If not, re-inject all SpringBoard tweaks and record the event
///   - If SpringBoard crashes too fast, SafeMode activates
final class RespringMonitor: ObservableObject {
    static let shared = RespringMonitor()

    @Published var isMonitoring = false
    @Published var lastRespringDate: Date?
    @Published var respringCount: Int = 0
    @Published var log: [String] = []

    private var timer: Timer?
    private var lastSpringBoardPID: Int32 = 0

    private init() {}

    func start() {
        guard !isMonitoring else { return }
        isMonitoring = true

        lastSpringBoardPID = findPID("SpringBoard")
        appendLog("Monitoring started (SpringBoard PID: \(lastSpringBoardPID > 0 ? "\(lastSpringBoardPID)" : "not found"))")

        timer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            self?.check()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isMonitoring = false
        appendLog("Monitoring stopped")
    }

    private func check() {
        let currentPID = findPID("SpringBoard")

        if currentPID != lastSpringBoardPID && lastSpringBoardPID > 0 {
            // SpringBoard restarted
            let wasRespring = currentPID > 0
            lastSpringBoardPID = currentPID

            if wasRespring {
                handleRespring(newPID: currentPID)
            } else {
                appendLog("SpringBoard died, waiting for restart...")
                SafeMode.shared.recordSpringBoardCrash()
            }
        } else if currentPID > 0 && lastSpringBoardPID <= 0 {
            // SpringBoard appeared (was not running before)
            lastSpringBoardPID = currentPID
            handleRespring(newPID: currentPID)
        } else {
            lastSpringBoardPID = currentPID
        }
    }

    private func handleRespring(newPID: Int32) {
        respringCount += 1
        lastRespringDate = Date()
        appendLog("Respring detected! New SpringBoard PID: \(newPID)")

        SafeMode.shared.recordSpringBoardCrash()

        guard SafeMode.shared.shouldAllowInjection() else {
            appendLog("Safe Mode active — skipping tweak injection")
            return
        }

        guard ExploitManager.shared.isReady else {
            appendLog("Exploit not ready — cannot reinject")
            return
        }

        // Re-inject SpringBoard tweaks
        DispatchQueue.global(qos: .userInitiated).async { [self] in
            appendLog("Re-injecting SpringBoard tweaks...")

            // Wait briefly for SpringBoard to finish launching
            Thread.sleep(forTimeInterval: 2.0)

            let persistence = TweakPersistence.shared
            var injected = 0

            // Re-trust and re-inject all saved SpringBoard tweaks
            for path in persistence.state.springBoardTweaks {
                guard FileManager.default.fileExists(atPath: path) else { continue }

                // Re-add to trust cache
                var cdhash = tc_cdhash_t()
                if tc_compute_cdhash(path, &cdhash) == 0 {
                    _ = tc_add_cdhash(&cdhash)
                }

                // Inject
                if pi_inject_springboard(path) == 0 {
                    injected += 1
                }
            }

            DispatchQueue.main.async { [self] in
                appendLog("Re-injected \(injected)/\(persistence.state.springBoardTweaks.count) tweaks")
                if injected > 0 {
                    // Successfully injected — clear crash counter after a delay
                    // If SpringBoard survives 15s, it's a good boot
                    DispatchQueue.main.asyncAfter(deadline: .now() + 15) {
                        if self.lastSpringBoardPID == newPID {
                            SafeMode.shared.recordSuccessfulBoot()
                            self.appendLog("SpringBoard stable — crash counter cleared")
                        }
                    }
                }
            }
        }
    }

    private func findPID(_ name: String) -> Int32 {
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0]
        var size = 0
        sysctl(&mib, 4, nil, &size, nil, 0)
        let count = size / MemoryLayout<kinfo_proc>.stride
        var procs = [kinfo_proc](repeating: kinfo_proc(), count: count)
        sysctl(&mib, 4, &procs, &size, nil, 0)
        for i in 0..<(size / MemoryLayout<kinfo_proc>.stride) {
            let pname = withUnsafePointer(to: procs[i].kp_proc.p_comm) { ptr in
                ptr.withMemoryRebound(to: CChar.self, capacity: 16) { String(cString: $0) }
            }
            if pname == name { return procs[i].kp_proc.p_pid }
        }
        return -1
    }

    private func appendLog(_ msg: String) {
        let entry = "[\(DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium))] \(msg)"
        DispatchQueue.main.async {
            self.log.append(entry)
            if self.log.count > 50 { self.log.removeFirst() }
        }
        NSLog("[RespringMonitor] %@", msg)
    }
}
