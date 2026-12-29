import Foundation
import Combine

/// Orchestrates the full jailbreak process: exploit → sandbox escape →
/// root elevation → cs_flags → bootstrap → trust cache → tweak injection.
final class JailbreakManager: ObservableObject {
    static let shared = JailbreakManager()

    enum JailbreakState: String {
        case idle = "Not Jailbroken"
        case exploiting = "Running Exploit..."
        case sandboxEscape = "Escaping Sandbox..."
        case rootElevation = "Elevating to Root..."
        case csFlagsPatch = "Patching Code Signing..."
        case bootstrap = "Installing Bootstrap..."
        case trustCache = "Setting Up Trust Cache..."
        case macfPatch = "Disabling MACF Enforcement..."
        case entitlementPatch = "Patching Entitlements..."
        case sptmBypass = "SPTM Bypass..."
        case kernelPatches = "Applying Kernel Patches..."
        case tweakDaemon = "Starting Tweak Daemon..."
        case complete = "Jailbroken"
        case failed = "Failed"
    }

    struct StepResult {
        let name: String
        let success: Bool
        let detail: String
    }

    @Published var state: JailbreakState = .idle
    @Published var progress: Double = 0
    @Published var log: [String] = []
    @Published var steps: [StepResult] = []
    @Published var isJailbroken = false
    @Published var isRoot = false
    @Published var isSandboxEscaped = false
    @Published var isBootstrapped = false

    private init() {
        checkState()
    }

    func checkState() {
        isRoot = is_root()
        isSandboxEscaped = SandboxEscape.shared.sandboxEscaped
        isBootstrapped = bootstrap_installed()
        isJailbroken = ExploitManager.shared.isReady && isSandboxEscaped && isBootstrapped
        if isJailbroken { state = .complete }
    }

    /// Run the full jailbreak sequence.
    func jailbreak() {
        guard state != .complete else {
            appendLog("Already jailbroken")
            return
        }

        steps = []
        log = []
        
        DispatchQueue.global(qos: .userInitiated).async { [self] in
            // Step 1: Exploit
            if !ExploitManager.shared.isReady {
                updateState(.exploiting, progress: 0.05)
                appendLog("Exploit should be run from the main launch screen first")
                addStep("Exploit", false, "Run exploit from launch screen")
                updateState(.failed, progress: 0)
                return
            }
            addStep("Exploit", true, "KRW active, kernel slide: 0x\(String(ds_get_kernel_slide(), radix: 16))")
            updateState(.sandboxEscape, progress: 0.15)

            // Step 2: Sandbox Escape
            appendLog("Escaping sandbox...")
            let sbxResult = SandboxEscape.shared.escapeSandbox()
            if !sbxResult {
                // Try VFS init as alternative
                let vfsResult = SandboxEscape.shared.initializeVFS()
                if !vfsResult {
                    addStep("Sandbox Escape", false, "sbx_escape and vfs_init both failed")
                    updateState(.failed, progress: 0.15)
                    return
                }
            }
            addStep("Sandbox Escape", true, "Filesystem access granted")
            DispatchQueue.main.async { self.isSandboxEscaped = true }
            updateState(.rootElevation, progress: 0.30)

            // Step 3: Root Elevation
            appendLog("Elevating to root...")
            let rootResult = root_elevate()
            if rootResult == 0 {
                addStep("Root Elevation", true, "uid=\(getuid()) gid=\(getgid())")
                DispatchQueue.main.async { self.isRoot = true }
            } else {
                addStep("Root Elevation", false, "Failed (code \(rootResult)) — continuing without root")
                appendLog("Root elevation failed — tweak injection will still work, but some features need root")
            }
            updateState(.csFlagsPatch, progress: 0.45)

            // Step 4: cs_flags Patch
            appendLog("Patching code signing flags...")
            let csResult = csflags_patch()
            if csResult == 0 {
                addStep("CS Flags Patch", true, "Platform binary + get-task-allow")
            } else {
                addStep("CS Flags Patch", false, "Failed (code \(csResult)) — using trust cache instead")
            }
            updateState(.bootstrap, progress: 0.55)

            // Step 5: Bootstrap
            appendLog("Installing bootstrap filesystem...")
            let bsResult = bootstrap_install()
            if bsResult == 0 {
                addStep("Bootstrap", true, bootstrap_installed() ? "/var/jb ready" : "Directories created")
                DispatchQueue.main.async { self.isBootstrapped = true }
            } else {
                addStep("Bootstrap", false, "Failed (code \(bsResult))")
            }
            updateState(.trustCache, progress: 0.70)

            // Step 6: Trust Cache Init
            appendLog("Initializing trust cache...")
            let tcResult = tc_init()
            if tcResult == 0 {
                addStep("Trust Cache", true, "\(tc_added_count()) entries")
            } else {
                addStep("Trust Cache", false, "Init failed (code \(tcResult))")
            }

            // Step 6b-pre: Kernel variable scan (diagnostics)
            appendLog("Scanning kernelcache for AMFI variables...")
            let scanResult = String(cString: kvar_scan_summary())
            for line in scanResult.components(separatedBy: "\n") where !line.isEmpty {
                appendLog(line)
            }

            // Step 6b: AMFI Disable (kernel variable patching)
            appendLog("Disabling AMFI enforcement...")
            let amfiErrors = amfi_disable()
            if amfiErrors == 0 {
                addStep("AMFI Disable", true, "All 4 variables patched — AMFI fully disabled")
            } else {
                addStep("AMFI Disable", amfiErrors < 3, "\(4 - amfiErrors)/4 patches applied")
            }

            // Step 6c: Environment Hook
            appendLog("Setting up environment hook...")
            let envResult = envhook_setup()
            if envResult == 0 {
                addStep("Environment Hook", true, "System-wide injection ready")
            } else {
                addStep("Environment Hook", false, "Failed (code \(envResult))")
            }

            // Step 6d: MACF Patch
            updateState(.macfPatch, progress: 0.73)
            appendLog("Disabling mac_proc_enforce...")
            let macfResult = macf_disable_proc_enforce()
            if macfResult == 0 {
                addStep("MACF Patch", true, "mac_proc_enforce disabled")
            } else {
                addStep("MACF Patch", false, "Failed (code \(macfResult)) — spawned binaries may face MACF checks")
            }

            // Step 6e: Entitlement Patch
            updateState(.entitlementPatch, progress: 0.76)
            appendLog("Patching entitlements for jailbreak processes...")
            let entResult = ent_patch_pid(getpid())
            if entResult == 0 {
                addStep("Entitlement Patch", true, "Platform entitlements active")
            } else {
                addStep("Entitlement Patch", false, "Failed (code \(entResult)) — cs_flags already set")
            }

            // Step 6f: SPTM Bypass
            updateState(.sptmBypass, progress: 0.79)
            appendLog("Attempting SPTM bypass via PTE manipulation...")
            let sptmInitResult = sptm_init()
            if sptmInitResult == 0 {
                let sptmVerify = sptm_verify()
                if sptmVerify == 0 {
                    addStep("SPTM Bypass", true, String(cString: sptm_status()))
                } else {
                    addStep("SPTM Bypass", false, String(cString: sptm_status()))
                }
            } else {
                addStep("SPTM Bypass", false, "Init failed (code \(sptmInitResult))")
            }

            // Step 6g: Kernel Patches (mount flags, JIT, exception handler)
            updateState(.kernelPatches, progress: 0.82)
            appendLog("Applying kernel patches...")
            let kpErrors = kpatch_apply_all()
            addStep("Kernel Patches", kpErrors == 0, String(cString: kpatch_summary()))

            // Step 7: Process Injection Init
            let piResult = pi_init()
            if piResult == 0 {
                addStep("Process Injection", true, "Ready")
            } else {
                addStep("Process Injection", false, "Init failed")
            }
            updateState(.tweakDaemon, progress: 0.85)

            // Step 8: Start Tweak Daemon
            appendLog("Starting tweak daemon...")
            DispatchQueue.main.async {
                if SafeMode.shared.shouldAllowInjection() {
                    TweakDaemon.shared.start()
                    self.addStep("Tweak Daemon", true, "Monitoring processes")
                } else {
                    self.addStep("Tweak Daemon", false, "Safe Mode active — skipped")
                }
            }

            // Step 9: Restore persisted tweaks
            appendLog("Restoring persisted tweaks...")
            DispatchQueue.main.async {
                TweakPersistence.shared.restoreAfterExploit()
                RespringMonitor.shared.start()
            }
            addStep("Persistence", true, "State restored")

            // Done
            updateState(.complete, progress: 1.0)
            appendLog("Jailbreak complete!")
            RebootPersistence.shared.markJailbroken()
            DispatchQueue.main.async { self.isJailbroken = true }
        }
    }

    /// Unjailbreak: remove bootstrap, stop daemon
    func unjailbreak() {
        TweakDaemon.shared.stop()
        RespringMonitor.shared.stop()
        bootstrap_remove()
        RebootPersistence.shared.markUnjailbroken()
        isJailbroken = false
        isBootstrapped = false
        state = .idle
        appendLog("Unjailbroken — bootstrap removed")
    }

    private func updateState(_ newState: JailbreakState, progress: Double) {
        DispatchQueue.main.async {
            self.state = newState
            self.progress = progress
        }
    }

    private func addStep(_ name: String, _ success: Bool, _ detail: String) {
        let step = StepResult(name: name, success: success, detail: detail)
        DispatchQueue.main.async { self.steps.append(step) }
        appendLog("\(success ? "✓" : "✗") \(name): \(detail)")
    }

    private func appendLog(_ msg: String) {
        let entry = "[\(DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium))] \(msg)"
        DispatchQueue.main.async { self.log.append(entry) }
        NSLog("[JailbreakManager] %@", msg)
    }
}
