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
                        InjectedTweakRow(tweak: tweak, injector: injector)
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

                Button(action: {
                    let result = injector.injectAllSpringBoardTweaks()
                    injector.lastError = result.failed > 0
                        ? "\(result.success) ok, \(result.failed) failed"
                        : "\(result.success) tweaks loaded"
                }) {
                    Label("Inject All SpringBoard Tweaks", systemImage: "bolt.fill")
                }
                .tint(.orange)
                .disabled(!injector.isReady || injector.springBoardTweaks.isEmpty)
            }

            // Daemon
            Section("Auto-Injection") {
                NavigationLink(destination: TweakDaemonView()) {
                    HStack {
                        Label("Tweak Daemon", systemImage: "clock.arrow.2.circlepath")
                        Spacer()
                        Circle()
                            .fill(TweakDaemon.shared.isRunning ? .green : .secondary.opacity(0.3))
                            .frame(width: 8, height: 8)
                    }
                }

                NavigationLink(destination: TweakPreferencesView()) {
                    Label("Tweak Preferences", systemImage: "slider.horizontal.3")
                }
            }

            // Trust Cache details
            if injector.trustCachePatched {
                Section("Trust Cache") {
                    LabeledContent("Entries Added", value: "\(injector.trustCacheCount)")
                    Button(action: { trustCacheAllTweaks() }) {
                        Label("Trust All Installed Dylibs", systemImage: "checkmark.shield")
                    }
                    .tint(.cyan)
                }
            }

            // Injection Log
            if !injector.injectionLog.isEmpty {
                Section("Log") {
                    ForEach(injector.injectionLog.suffix(10).reversed(), id: \.self) { entry in
                        Text(entry)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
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

    private func trustCacheAllTweaks() {
        var added = 0
        for tweak in injector.installedTweaks where tweak.enabled {
            if injector.addToTrustCache(path: tweak.path) { added += 1 }
        }
        injector.lastError = "Trusted \(added) dylibs"
    }
}

// MARK: – Tweak Row

struct InjectedTweakRow: View {
    let tweak: InstalledTweak
    @ObservedObject var injector: TweakInjector
    @State private var showActions = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(tweak.name)
                            .font(.subheadline.weight(.medium))
                        if tweak.injected {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.caption2)
                                .foregroundColor(.green)
                        }
                    }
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

            if !tweak.targetBundles.isEmpty {
                Text(tweak.targetBundles.joined(separator: ", "))
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundColor(.cyan.opacity(0.7))
                    .lineLimit(1)
            }
        }
        .contentShape(Rectangle())
        .onLongPressGesture { showActions = true }
        .confirmationDialog("\(tweak.name)", isPresented: $showActions) {
            Button("Uninstall", role: .destructive) {
                injector.uninstallTweak(tweak)
            }
            if tweak.enabled && !tweak.targetBundles.isEmpty {
                Button("Inject into SpringBoard") {
                    _ = injector.injectIntoSpringBoard(tweak.path)
                }
            }
            Button("Add to Trust Cache") {
                _ = injector.addToTrustCache(path: tweak.path)
            }
        }
    }
}

// MARK: – Process Injection

struct ProcessInjectionView: View {
    @ObservedObject var injector: TweakInjector
    @State private var processes: [InjectionProcessInfo] = []
    @State private var selectedPID: Int?
    @State private var dylibPath = ""
    @State private var injectionResult = ""

    var body: some View {
        Form {
            Section("Target Process") {
                List {
                    ForEach(Array(processes.prefix(50))) { proc in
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
            return InjectionProcessInfo(pid: Int(proc.kp_proc.p_pid), name: name, memory: "")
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
    @Published var trustCacheCount: UInt32 = 0
    @Published var installedTweaks: [InstalledTweak] = []
    @Published var springBoardTweaks: [InstalledTweak] = []
    @Published var showFilePicker = false
    @Published var showDebPicker = false
    @Published var injectionLog: [String] = []
    @Published var lastError: String?

    let tweakPaths = [
        "/var/jb/Library/MobileSubstrate/DynamicLibraries",
        "/Library/MobileSubstrate/DynamicLibraries",
        "/var/jb/Library/TweakInject",
        "/Library/TweakInject",
    ]

    private func log(_ message: String) {
        let entry = "[\(DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium))] \(message)"
        DispatchQueue.main.async { self.injectionLog.append(entry) }
        NSLog("[TweakInjector] %@", message)
    }

    func initialize() {
        guard ExploitManager.shared.isReady else {
            lastError = "Exploit not ready"
            return
        }
        log("Initializing injection engine...")

        // 1. Init trust cache subsystem
        let tcResult = tc_init()
        if tcResult == 0 {
            trustCachePatched = true
            log("Trust cache subsystem initialized")
        } else {
            log("Trust cache init returned \(tcResult) — using fallback mode")
            trustCachePatched = false
        }

        // 2. Init process injection subsystem
        let piResult = pi_init()
        if piResult == 0 {
            log("Process injection subsystem initialized")
        } else {
            log("Process injection init returned \(piResult)")
        }

        // 3. Scan for installed tweaks
        scanTweaks()
        isReady = true
        log("Engine ready — \(installedTweaks.count) tweaks found")
    }

    // MARK: – Trust Cache

    func patchTrustCache() {
        guard ExploitManager.shared.isReady else { return }
        let result = tc_init()
        trustCachePatched = (result == 0)
        trustCacheCount = tc_added_count()
    }

    func addToTrustCache(path: String) -> Bool {
        var cdhash = tc_cdhash_t()
        guard tc_compute_cdhash(path, &cdhash) == 0 else {
            log("Failed to compute CDHash for \(path)")
            return false
        }

        if tc_is_trusted(&cdhash) {
            log("Already trusted: \((path as NSString).lastPathComponent)")
            return true
        }

        let result = tc_add_cdhash(&cdhash)
        if result == 0 {
            trustCacheCount = tc_added_count()
            log("Added to trust cache: \((path as NSString).lastPathComponent)")
            TweakPersistence.shared.markTrusted(path)
            return true
        }
        log("Trust cache add failed (\(result)): \((path as NSString).lastPathComponent)")
        return false
    }

    func addToTrustCache(cdHash: Data) -> Bool {
        guard cdHash.count >= 20 else { return false }
        var cdhash = tc_cdhash_t()
        cdHash.withUnsafeBytes { ptr in
            memcpy(&cdhash.bytes, ptr.baseAddress!, 20)
        }
        let result = tc_add_cdhash(&cdhash)
        if result == 0 { trustCacheCount = tc_added_count() }
        return result == 0
    }

    // MARK: – Scanning

    func scanTweaks() {
        var tweaks: [InstalledTweak] = []
        var sbTweaks: [InstalledTweak] = []

        for dir in tweakPaths {
            let files = SandboxEscape.shared.listDirectory(at: dir)
            for file in files {
                let isDisabled = file.hasSuffix(".dylib.disabled")
                guard file.hasSuffix(".dylib") || isDisabled else { continue }

                let fullPath = (dir as NSString).appendingPathComponent(file)
                let baseName = isDisabled
                    ? (file as NSString).deletingPathExtension.replacingOccurrences(of: ".dylib", with: "")
                    : (file as NSString).deletingPathExtension
                let plistName = baseName + ".plist"
                let plistPath = (dir as NSString).appendingPathComponent(plistName)
                let hasFilter = SandboxEscape.shared.fileExists(at: plistPath)

                var targetBundles: [String] = []
                if hasFilter, let data = SandboxEscape.shared.readFile(at: plistPath),
                   let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
                   let filter = plist["Filter"] as? [String: Any],
                   let bundles = filter["Bundles"] as? [String] {
                    targetBundles = bundles
                }

                let tweak = InstalledTweak(
                    name: baseName,
                    path: fullPath,
                    filterPath: hasFilter ? plistPath : nil,
                    enabled: !isDisabled,
                    targetBundles: targetBundles
                )
                tweaks.append(tweak)

                if targetBundles.contains("com.apple.springboard") {
                    sbTweaks.append(tweak)
                }
            }
        }

        installedTweaks = tweaks.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        springBoardTweaks = sbTweaks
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
        let fileName = url.lastPathComponent
        let dest = (destDir as NSString).appendingPathComponent(fileName)

        guard let data = try? Data(contentsOf: url) else {
            log("Failed to read \(fileName)")
            return
        }

        // Ensure destination directory exists
        let fm = FileManager.default
        if !fm.fileExists(atPath: destDir) {
            try? fm.createDirectory(atPath: destDir, withIntermediateDirectories: true)
        }

        guard SandboxEscape.shared.writeFile(data, to: dest) else {
            log("Failed to write \(fileName) to \(destDir)")
            return
        }

        // Add to trust cache
        _ = addToTrustCache(path: dest)

        log("Installed \(fileName)")
        scanTweaks()
    }

    func installDeb(from url: URL) {
        guard isReady else { return }
        guard let data = try? Data(contentsOf: url) else {
            log("Failed to read .deb")
            return
        }
        extractAndInstallDeb(data, name: url.lastPathComponent)
        scanTweaks()
    }

    // MARK: – Injection

    func injectDylib(_ path: String, intoPID pid: Int) -> Bool {
        guard isReady else {
            lastError = "Engine not ready"
            return false
        }

        // Add to trust cache first
        _ = addToTrustCache(path: path)

        let result = pi_inject_dylib(Int32(pid), path)
        if result == 0 {
            log("Injected \((path as NSString).lastPathComponent) into PID \(pid)")
            if let idx = installedTweaks.firstIndex(where: { $0.path == path }) {
                installedTweaks[idx].injected = true
            }
            return true
        }

        let err = String(cString: pi_last_error())
        lastError = err
        log("Injection failed: \(err)")
        return false
    }

    func injectIntoSpringBoard(_ path: String) -> Bool {
        guard isReady else {
            lastError = "Engine not ready"
            return false
        }

        _ = addToTrustCache(path: path)

        let result = pi_inject_springboard(path)
        if result == 0 {
            log("Injected \((path as NSString).lastPathComponent) into SpringBoard")
            TweakPersistence.shared.markSpringBoardTweak(path)
            return true
        }

        let err = String(cString: pi_last_error())
        lastError = err
        log("SpringBoard injection failed: \(err)")
        return false
    }

    func injectAllSpringBoardTweaks() -> (success: Int, failed: Int) {
        var ok = 0, fail = 0
        for tweak in springBoardTweaks where tweak.enabled {
            if injectIntoSpringBoard(tweak.path) { ok += 1 }
            else { fail += 1 }
        }
        log("Batch SB inject: \(ok) ok, \(fail) failed")
        return (ok, fail)
    }

    // MARK: – Enable/Disable

    func setTweakEnabled(_ tweak: InstalledTweak, enabled: Bool) {
        let currentPath = tweak.path
        let disabledPath = currentPath.hasSuffix(".disabled") ? currentPath : currentPath + ".disabled"
        let enabledPath = currentPath.hasSuffix(".disabled")
            ? String(currentPath.dropLast(".disabled".count))
            : currentPath

        if enabled {
            if SandboxEscape.shared.fileExists(at: disabledPath) {
                try? FileManager.default.moveItem(atPath: disabledPath, toPath: enabledPath)
            }
        } else {
            if SandboxEscape.shared.fileExists(at: enabledPath) {
                try? FileManager.default.moveItem(atPath: enabledPath, toPath: disabledPath)
            }
        }

        log("\(tweak.name) \(enabled ? "enabled" : "disabled")")
        scanTweaks()
    }

    func uninstallTweak(_ tweak: InstalledTweak) {
        try? FileManager.default.removeItem(atPath: tweak.path)
        if let filter = tweak.filterPath {
            try? FileManager.default.removeItem(atPath: filter)
        }
        log("Uninstalled \(tweak.name)")
        scanTweaks()
    }

    // MARK: – .deb Extraction

    private func extractAndInstallDeb(_ data: Data, name: String) {
        log("Extracting \(name)...")

        // ar archive format:
        // "!<arch>\n" magic (8 bytes)
        // Then entries: 60-byte header + content (padded to even)
        guard data.count > 8 else {
            log("Invalid .deb: too small")
            return
        }

        let magic = String(data: data.prefix(8), encoding: .ascii)
        guard magic == "!<arch>\n" else {
            log("Invalid .deb: bad magic")
            return
        }

        var offset = 8
        var dataArchive: Data?
        var controlArchive: Data?

        while offset + 60 <= data.count {
            let headerData = data[offset..<offset+60]
            guard let header = String(data: headerData, encoding: .ascii) else { break }

            let fileName = header.prefix(16).trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "/", with: "")
            let sizeStr = header.dropFirst(48).prefix(10).trimmingCharacters(in: .whitespaces)
            guard let size = Int(sizeStr) else { break }

            offset += 60
            let entryData = data[offset..<min(offset+size, data.count)]
            offset += size
            if offset % 2 != 0 { offset += 1 } // padding

            if fileName.hasPrefix("data.tar") {
                dataArchive = Data(entryData)
            } else if fileName.hasPrefix("control.tar") {
                controlArchive = Data(entryData)
            }
        }

        // Extract data archive to filesystem
        if let archive = dataArchive {
            let extracted = decompressAndExtractTar(archive)
            var installed = 0
            for (path, contents) in extracted {
                // Only install to known tweak paths
                if path.hasSuffix(".dylib") || path.hasSuffix(".plist") {
                    let fullPath: String
                    if path.hasPrefix("/") {
                        fullPath = path
                    } else {
                        fullPath = "/var/jb/" + path
                    }
                    if SandboxEscape.shared.writeFile(contents, to: fullPath) {
                        installed += 1
                        // Trust cache for dylibs
                        if path.hasSuffix(".dylib") {
                            _ = addToTrustCache(path: fullPath)
                        }
                    }
                }
            }
            log("Extracted \(installed) files from \(name)")
        } else {
            log("No data archive found in \(name)")
        }

        // Parse control for metadata
        if let control = controlArchive {
            let files = decompressAndExtractTar(control)
            if let controlFile = files.first(where: { $0.0.hasSuffix("control") || $0.0 == "./control" }) {
                if let text = String(data: controlFile.1, encoding: .utf8) {
                    log("Package info:\n\(text.prefix(500))")
                }
            }
        }
    }

    private func decompressAndExtractTar(_ data: Data) -> [(String, Data)] {
        // Try gzip decompression first (most common for .deb)
        var decompressed = data
        if data.count >= 2, data[0] == 0x1f, data[1] == 0x8b {
            if let gunzipped = gunzip(data) {
                decompressed = gunzipped
            }
        }

        // Parse tar format
        var results: [(String, Data)] = []
        var offset = 0

        while offset + 512 <= decompressed.count {
            let headerBlock = decompressed[offset..<offset+512]

            // Check for null block (end of archive)
            if headerBlock.allSatisfy({ $0 == 0 }) { break }

            // Extract filename (0-100) and size (124-136) from tar header
            guard let name = extractTarString(headerBlock, range: 0..<100) else { break }
            guard let sizeStr = extractTarString(headerBlock, range: 124..<136) else { break }
            let size = Int(sizeStr.trimmingCharacters(in: .whitespaces), radix: 8) ?? 0
            let typeFlag = headerBlock[offset == 0 ? 156 : headerBlock.startIndex + 156]

            offset += 512

            if size > 0 && typeFlag != 53 { // 53 = '5' = directory
                let end = min(offset + size, decompressed.count)
                let content = Data(decompressed[offset..<end])
                if !name.isEmpty {
                    results.append((name, content))
                }
            }

            // Advance past content blocks (512-byte aligned)
            offset += ((size + 511) / 512) * 512
        }

        return results
    }

    private func extractTarString(_ data: Data, range: Range<Int>) -> String? {
        let slice = data[data.startIndex + range.lowerBound ..< data.startIndex + range.upperBound]
        guard let str = String(data: slice, encoding: .ascii) else { return nil }
        return str.replacingOccurrences(of: "\0", with: "")
    }

    private func gunzip(_ data: Data) -> Data? {
        // Use zlib (linked via bridging header)
        var stream = z_stream()
        stream.next_in = UnsafeMutablePointer<UInt8>(mutating: (data as NSData).bytes.bindMemory(to: UInt8.self, capacity: data.count))
        stream.avail_in = UInt32(data.count)

        guard inflateInit2_(&stream, 15 + 32, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size)) == Z_OK else {
            return nil
        }

        var result = Data()
        let bufferSize = 65536
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { buffer.deallocate() }

        repeat {
            stream.next_out = buffer
            stream.avail_out = UInt32(bufferSize)
            let status = inflate(&stream, Z_NO_FLUSH)
            guard status == Z_OK || status == Z_STREAM_END else {
                inflateEnd(&stream)
                return nil
            }
            let written = bufferSize - Int(stream.avail_out)
            result.append(buffer, count: written)
            if status == Z_STREAM_END { break }
        } while stream.avail_in > 0

        inflateEnd(&stream)
        return result
    }
}

struct InjectionProcessInfo: Identifiable {
    let pid: Int
    let name: String
    let memory: String
    var id: Int { pid }
}

struct InstalledTweak: Identifiable {
    let id: String
    let name: String
    let path: String
    let filterPath: String?
    var enabled: Bool
    var bundleID: String?
    var targetBundles: [String]
    var injected: Bool

    init(name: String, path: String, filterPath: String?, enabled: Bool,
         bundleID: String? = nil, targetBundles: [String] = [], injected: Bool = false) {
        self.id = path
        self.name = name
        self.path = path
        self.filterPath = filterPath
        self.enabled = enabled
        self.bundleID = bundleID
        self.targetBundles = targetBundles
        self.injected = injected
    }
}
