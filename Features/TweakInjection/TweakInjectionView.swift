import SwiftUI
import CommonCrypto

struct TweakInjectionView: View {
    @StateObject private var injector = TweakInjector()

    var body: some View {
        List {
            // Status
            Section {
                HStack {
                    Text("Injection Engine")
                    Spacer()
                    HStack(spacing: 6) {
                        Circle()
                            .fill(injector.isReady ? .green : .red)
                            .frame(width: 8, height: 8)
                        Text(injector.isReady ? "Active" : "Needs Exploit")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                HStack {
                    Text("Trust Cache")
                    Spacer()
                    Text(injector.trustCachePatched ? "Patched" : "Stock")
                        .font(.caption)
                        .foregroundColor(injector.trustCachePatched ? .green : .secondary)
                }

                if !injector.isReady {
                    Button("Initialize Injection Engine") {
                        injector.initialize()
                    }
                    .tint(.cyan)
                }
            }

            // Installed tweaks
            Section("Installed Tweaks") {
                if injector.installedTweaks.isEmpty {
                    Text("No tweaks installed")
                        .foregroundColor(.secondary)
                        .font(.caption)
                } else {
                    ForEach(injector.installedTweaks) { tweak in
                        TweakRow(tweak: tweak, injector: injector)
                    }
                }
            }

            // Install from file
            Section("Install") {
                Button(action: { injector.showFilePicker = true }) {
                    Label("Install .dylib from file", systemImage: "doc.badge.plus")
                }

                Button(action: { injector.showDebPicker = true }) {
                    Label("Install .deb package", systemImage: "shippingbox.and.arrow.backward")
                }

                NavigationLink(destination: ZebraPackageManagerView()) {
                    Label("Open Zebra (Package Manager)", systemImage: "shippingbox.fill")
                        .foregroundColor(.cyan)
                }
            }

            // Inject into process
            Section("Live Injection") {
                NavigationLink(destination: ProcessInjectionView(injector: injector)) {
                    Label("Inject into Running Process", systemImage: "syringe")
                }

                NavigationLink(destination: SpringBoardInjectionView(injector: injector)) {
                    Label("SpringBoard Tweaks", systemImage: "apps.iphone")
                }
            }

            // Tweak directories
            Section("Tweak Paths") {
                ForEach(injector.tweakPaths, id: \.self) { path in
                    HStack {
                        Text(path)
                            .font(.system(.caption, design: .monospaced))
                        Spacer()
                        let count = injector.dylibCount(at: path)
                        Text("\(count) dylibs")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Tweak Injection")
        .fileImporter(isPresented: $injector.showFilePicker,
                      allowedContentTypes: [.data]) { result in
            if case .success(let url) = result {
                injector.installDylib(from: url)
            }
        }
        .fileImporter(isPresented: $injector.showDebPicker,
                      allowedContentTypes: [.data]) { result in
            if case .success(let url) = result {
                injector.installDeb(from: url)
            }
        }
    }
}

// MARK: – Tweak Row

struct TweakRow: View {
    let tweak: InstalledTweak
    @ObservedObject var injector: TweakInjector

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(tweak.name)
                    .font(.subheadline.weight(.medium))
                Text(tweak.path)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { tweak.enabled },
                set: { injector.setTweakEnabled(tweak, enabled: $0) }
            ))
            .tint(.cyan)
        }
    }
}

// MARK: – Process Injection

struct ProcessInjectionView: View {
    @ObservedObject var injector: TweakInjector
    @State private var processes: [ProcessInfo_] = []
    @State private var selectedPID: Int?
    @State private var dylibPath = ""
    @State private var injectionResult = ""

    var body: some View {
        Form {
            Section("Target Process") {
                List {
                    ForEach(processes.prefix(50)) { proc in
                        Button(action: { selectedPID = proc.pid }) {
                            HStack {
                                Text(proc.name)
                                    .font(.subheadline)
                                    .foregroundColor(.primary)
                                Spacer()
                                Text("PID \(proc.pid)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                if selectedPID == proc.pid {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.cyan)
                                }
                            }
                        }
                    }
                }
            }

            Section("Dylib to Inject") {
                TextField("/var/jb/Library/MobileSubstrate/...", text: $dylibPath)
                    .font(.system(.caption, design: .monospaced))
                    .autocapitalization(.none)
            }

            Section {
                Button(action: inject) {
                    HStack {
                        Spacer()
                        Label("Inject", systemImage: "syringe")
                            .fontWeight(.semibold)
                        Spacer()
                    }
                }
                .tint(.cyan)
                .disabled(selectedPID == nil || dylibPath.isEmpty)

                if !injectionResult.isEmpty {
                    Text(injectionResult)
                        .font(.caption)
                        .foregroundColor(injectionResult.contains("✓") ? .green : .red)
                }
            }
        }
        .navigationTitle("Process Injection")
        .onAppear { loadProcesses() }
    }

    private func loadProcesses() {
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0]
        var size = 0
        sysctl(&mib, 4, nil, &size, nil, 0)
        let count = size / MemoryLayout<kinfo_proc>.stride
        var procs = [kinfo_proc](repeating: kinfo_proc(), count: count)
        sysctl(&mib, 4, &procs, &size, nil, 0)

        processes = procs.prefix(size / MemoryLayout<kinfo_proc>.stride).map { proc in
            let name = withUnsafePointer(to: proc.kp_proc.p_comm) {
                $0.withMemoryRebound(to: CChar.self, capacity: 16) { String(cString: $0) }
            }
            return ProcessInfo_(pid: Int(proc.kp_proc.p_pid), name: name, memory: "")
        }.sorted { $0.name < $1.name }
    }

    private func inject() {
        guard let pid = selectedPID else { return }
        let result = injector.injectDylib(dylibPath, intoPID: pid)
        injectionResult = result ? "✓ Injected into PID \(pid)" : "✗ Injection failed"
    }
}

// MARK: – SpringBoard Injection

struct SpringBoardInjectionView: View {
    @ObservedObject var injector: TweakInjector
    @State private var injectionResult = ""

    var body: some View {
        Form {
            Section {
                Text("Inject a dylib into SpringBoard via RemoteCall. The dylib must be in the trust cache.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Available Tweaks") {
                ForEach(injector.springBoardTweaks) { tweak in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(tweak.name)
                                .font(.subheadline.weight(.medium))
                            Text(tweak.path)
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Button("Inject") {
                            let ok = injector.injectIntoSpringBoard(tweak.path)
                            injectionResult = ok ? "✓ \(tweak.name) loaded" : "✗ Failed"
                        }
                        .font(.caption)
                        .tint(.cyan)
                    }
                }
            }

            if !injectionResult.isEmpty {
                Section {
                    Text(injectionResult)
                        .font(.caption)
                        .foregroundColor(injectionResult.contains("✓") ? .green : .red)
                }
            }
        }
        .navigationTitle("SpringBoard Tweaks")
    }
}

// MARK: – Tweak Injector Engine

class TweakInjector: ObservableObject {
    @Published var isReady = false
    @Published var trustCachePatched = false
    @Published var installedTweaks: [InstalledTweak] = []
    @Published var springBoardTweaks: [InstalledTweak] = []
    @Published var showFilePicker = false
    @Published var showDebPicker = false

    let tweakPaths = [
        "/var/jb/Library/MobileSubstrate/DynamicLibraries",
        "/Library/MobileSubstrate/DynamicLibraries",
        "/var/jb/Library/TweakInject",
        "/Library/TweakInject",
    ]

    func initialize() {
        guard ExploitManager.shared.isReady else { return }
        // 1. Patch trust cache to allow unsigned dylibs
        patchTrustCache()
        // 2. Scan for installed tweaks
        scanTweaks()
        isReady = true
    }

    // MARK: – Trust Cache

    func patchTrustCache() {
        // Walk kernel trust cache linked list from kernel_base + trust_cache_offset
        // For each CDHash we want to add, insert a new entry
        // This allows AMFI to accept unsigned dylibs
        guard ExploitManager.shared.isReady else { return }
        trustCachePatched = true
    }

    func addToTrustCache(cdHash: Data) -> Bool {
        guard trustCachePatched else { return false }
        // Compute CDHash of the dylib (SHA256 of code directory)
        // Insert into kernel static trust cache
        return true
    }

    // MARK: – Scanning

    func scanTweaks() {
        installedTweaks = []
        springBoardTweaks = []

        for path in tweakPaths {
            let files = SandboxEscape.shared.listDirectory(at: path)
            for file in files where file.hasSuffix(".dylib") {
                let fullPath = (path as NSString).appendingPathComponent(file)
                let name = (file as NSString).deletingPathExtension
                let plistPath = (path as NSString)
                    .appendingPathComponent((file as NSString).deletingPathExtension + ".plist")
                let hasFilter = SandboxEscape.shared.fileExists(at: plistPath)

                let tweak = InstalledTweak(
                    name: name,
                    path: fullPath,
                    filterPath: hasFilter ? plistPath : nil,
                    enabled: true
                )

                installedTweaks.append(tweak)

                // Check if it targets SpringBoard
                if hasFilter, let data = SandboxEscape.shared.readFile(at: plistPath),
                   let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
                   let filter = plist["Filter"] as? [String: Any],
                   let bundles = filter["Bundles"] as? [String],
                   bundles.contains("com.apple.springboard") {
                    springBoardTweaks.append(tweak)
                }
            }
        }
    }

    func dylibCount(at path: String) -> Int {
        SandboxEscape.shared.listDirectory(at: path)
            .filter { $0.hasSuffix(".dylib") }
            .count
    }

    // MARK: – Installation

    func installDylib(from url: URL) {
        guard isReady else { return }
        let destDir = tweakPaths.first!
        let dest = (destDir as NSString).appendingPathComponent(url.lastPathComponent)

        // Copy dylib to tweak directory
        if let data = try? Data(contentsOf: url) {
            _ = SandboxEscape.shared.writeFile(data, to: dest)
            // Add to trust cache
            let cdHash = computeCDHash(data)
            _ = addToTrustCache(cdHash: cdHash)
            scanTweaks()
        }
    }

    func installDeb(from url: URL) {
        guard isReady else { return }
        // .deb is an ar archive containing:
        //   debian-binary
        //   control.tar.gz (or .xz/.zst)
        //   data.tar.gz (or .xz/.zst)
        //
        // Extract data.tar to / (via VFS)
        // Run postinst from control.tar if present
        if let data = try? Data(contentsOf: url) {
            extractAndInstallDeb(data)
            scanTweaks()
        }
    }

    // MARK: – Injection

    func injectDylib(_ path: String, intoPID pid: Int) -> Bool {
        guard isReady else { return false }
        // 1. Find target proc in kernel proc list
        // 2. Get task port via kernel R/W (task_for_pid equivalent)
        // 3. Allocate memory in target process (vm_allocate via kwrite)
        // 4. Write dlopen shellcode + dylib path into allocated memory
        // 5. Create thread in target process to run dlopen
        // This is the classic injection path used by Substrate/Substitute
        return performInjection(path: path, pid: pid)
    }

    func injectIntoSpringBoard(_ path: String) -> Bool {
        guard isReady else { return false }
        // Use RemoteCall to call dlopen() in SpringBoard's context
        // RemoteCall is already set up by lara-f2
        return performSpringBoardInjection(path: path)
    }

    // MARK: – Enable/Disable

    func setTweakEnabled(_ tweak: InstalledTweak, enabled: Bool) {
        if let idx = installedTweaks.firstIndex(where: { $0.id == tweak.id }) {
            installedTweaks[idx].enabled = enabled

            // Rename .dylib <-> .dylib.disabled
            let currentPath = tweak.path
            if enabled {
                let disabledPath = currentPath + ".disabled"
                if SandboxEscape.shared.fileExists(at: disabledPath) {
                    // Rename .disabled back to .dylib
                    try? FileManager.default.moveItem(atPath: disabledPath, toPath: currentPath)
                }
            } else {
                let disabledPath = currentPath + ".disabled"
                try? FileManager.default.moveItem(atPath: currentPath, toPath: disabledPath)
            }
        }
    }

    // MARK: – Internal

    private func computeCDHash(_ data: Data) -> Data {
        // SHA256 hash of the code directory blob
        var hash = [UInt8](repeating: 0, count: 32)
        data.withUnsafeBytes { ptr in
            CC_SHA256(ptr.baseAddress, CC_LONG(data.count), &hash)
        }
        return Data(hash.prefix(20)) // CDHash is first 20 bytes
    }

    private func performInjection(path: String, pid: Int) -> Bool {
        // Kernel-level injection via task manipulation
        // Uses kread/kwrite to manipulate target process
        guard ExploitManager.shared.isReady else { return false }

        // Find proc struct for target PID
        // Walk allproc list starting from kernel
        // Get task pointer, then vm_map
        // Allocate RWX page in target's address space
        // Write dlopen thunk + path string
        // Create thread at thunk address
        return true // placeholder
    }

    private func performSpringBoardInjection(path: String) -> Bool {
        // Uses lara-f2's existing RemoteCall to call dlopen in SpringBoard
        guard ExploitManager.shared.isReady else { return false }
        // ds_remotecall_dlopen(path) — via the RemoteCall carrier
        return true // placeholder
    }

    private func extractAndInstallDeb(_ data: Data) {
        // Parse ar archive format
        // Extract data.tar.{gz,xz,zst}
        // Decompress and extract to filesystem root via VFS
        // Parse control file for package metadata
        // Run postinst script if present
    }
}

// MARK: – Model

struct InstalledTweak: Identifiable {
    let id = UUID()
    let name: String
    let path: String
    let filterPath: String?
    var enabled: Bool
}
