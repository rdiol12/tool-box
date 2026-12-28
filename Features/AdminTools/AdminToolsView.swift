import SwiftUI

struct AdminToolsView: View {
    var body: some View {
        List {
            Section("System") {
                FeatureRow(icon: "cpu", title: "System Info",
                           subtitle: "Device, kernel, memory, storage",
                           destination: AnyView(ToolboxSystemInfoView()))
                FeatureRow(icon: "list.bullet.rectangle", title: "Process Manager",
                           subtitle: "View & manage running processes",
                           destination: AnyView(ProcessManagerView()))
                FeatureRow(icon: "doc.text.magnifyingglass", title: "System Log",
                           subtitle: "Live syslog / os_log stream",
                           destination: AnyView(SystemLogView()))
                FeatureRow(icon: "exclamationmark.triangle", title: "Crash Logs",
                           subtitle: "Browse crash reports",
                           destination: AnyView(PlaceholderView(title: "Crash Logs")))
            }

            Section("Configuration") {
                FeatureRow(icon: "doc.text", title: "Plist Editor",
                           subtitle: "Browse & edit any plist file",
                           destination: AnyView(PlistBrowserView()))
                FeatureRow(icon: "gearshape.2", title: "MobileGestalt",
                           subtitle: "Edit device feature flags",
                           destination: AnyView(MobileGestaltView()))
                FeatureRow(icon: "lock.doc", title: "Entitlements",
                           subtitle: "Inspect app entitlements",
                           destination: AnyView(PlaceholderView(title: "Entitlements")))
                FeatureRow(icon: "checkmark.seal", title: "Certificates",
                           subtitle: "Manage root CA certificates",
                           destination: AnyView(PlaceholderView(title: "Certificates")))
            }

            Section("Apps") {
                FeatureRow(icon: "app.badge.checkmark", title: "App Manager",
                           subtitle: "Browse app containers & data",
                           destination: AnyView(AppManagerView()))
                FeatureRow(icon: "eye.slash", title: "Hidden Icons",
                           subtitle: "Show hidden system apps",
                           destination: AnyView(PlaceholderView(title: "Hidden Icons")))
                FeatureRow(icon: "bolt.circle", title: "JIT Enabler",
                           subtitle: "Enable JIT for sideloaded apps",
                           destination: AnyView(PlaceholderView(title: "JIT")))
            }

            Section("Maintenance") {
                FeatureRow(icon: "arrow.clockwise", title: "OTA Updates",
                           subtitle: "Block / unblock OTA updates",
                           destination: AnyView(OTAControlView()))
                FeatureRow(icon: "hourglass", title: "Screen Time",
                           subtitle: "Bypass Screen Time restrictions",
                           destination: AnyView(PlaceholderView(title: "Screen Time")))
                FeatureRow(icon: "trash", title: "Cache Cleaner",
                           subtitle: "Clear system & app caches",
                           destination: AnyView(PlaceholderView(title: "Cache Cleaner")))
            }
        }
        .navigationTitle("Admin Tools")
    }
}

// MARK: – System Info

struct ToolboxSystemInfoView: View {
    @EnvironmentObject var exploit: ExploitManager

    var body: some View {
        List {
            Section("Device") {
                InfoRow(label: "Model", value: machineString())
                InfoRow(label: "Name", value: UIDevice.current.name)
                InfoRow(label: "iOS", value: UIDevice.current.systemVersion)
                InfoRow(label: "Build", value: buildString())
            }

            Section("Kernel") {
                InfoRow(label: "Base", value: String(format: "0x%llX", exploit.kernelBase))
                InfoRow(label: "Slide", value: String(format: "0x%llX", exploit.kernelSlide))
                InfoRow(label: "MTE", value: exploit.isMTEEnabled ? "Enabled" : "Disabled")
                InfoRow(label: "Terminus", value: exploit.isTerminusReady ? "Active" : "N/A")
                InfoRow(label: "Carrier", value: exploit.carrierActive ? "Active" : "Inactive")
                InfoRow(label: "Load Count", value: "\(exploit.loadCount)")
            }

            Section("Memory") {
                InfoRow(label: "Physical", value: formatBytes(ProcessInfo.processInfo.physicalMemory))
                InfoRow(label: "Active Processors", value: "\(ProcessInfo.processInfo.activeProcessorCount)")
            }

            Section("Storage") {
                if let attrs = try? FileManager.default.attributesOfFileSystem(forPath: "/") {
                    InfoRow(label: "Total", value: formatBytes(attrs[.systemSize] as? UInt64 ?? 0))
                    InfoRow(label: "Free", value: formatBytes(attrs[.systemFreeSize] as? UInt64 ?? 0))
                }
            }
        }
        .navigationTitle("System Info")
    }

    private func machineString() -> String {
        var size = 0
        sysctlbyname("hw.machine", nil, &size, nil, 0)
        var machine = [CChar](repeating: 0, count: size)
        sysctlbyname("hw.machine", &machine, &size, nil, 0)
        return String(cString: machine)
    }

    private func buildString() -> String {
        var size = 0
        sysctlbyname("kern.osversion", nil, &size, nil, 0)
        var build = [CChar](repeating: 0, count: size)
        sysctlbyname("kern.osversion", &build, &size, nil, 0)
        return String(cString: build)
    }

    private func formatBytes(_ bytes: UInt64) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }
}

// MARK: – Process Manager

struct ProcessManagerView: View {
    @State private var processes: [ProcessInfo_] = []
    @State private var searchText = ""

    var filtered: [ProcessInfo_] {
        if searchText.isEmpty { return processes }
        return processes.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        List {
            ForEach(filtered) { proc in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(proc.name)
                            .font(.subheadline.weight(.medium))
                        Text("PID: \(proc.pid)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Text(proc.memory)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .searchable(text: $searchText, prompt: "Filter processes")
        .navigationTitle("Processes")
        .onAppear { loadProcesses() }
        .refreshable { loadProcesses() }
    }

    private func loadProcesses() {
        // Read process list from kernel proc linked list via kread
        // Or use sysctl KERN_PROC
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
            return ProcessInfo_(
                pid: Int(proc.kp_proc.p_pid),
                name: name,
                memory: ""
            )
        }.sorted { $0.pid < $1.pid }
    }
}

struct ProcessInfo_: Identifiable {
    let id = UUID()
    let pid: Int
    let name: String
    let memory: String
}

// MARK: – System Log

struct SystemLogView: View {
    @State private var logLines: [String] = []
    @State private var isStreaming = false
    @State private var filter = ""

    var body: some View {
        VStack(spacing: 0) {
            // Log output
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(Array(logLines.enumerated()), id: \.offset) { idx, line in
                            Text(line)
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundColor(logColor(line))
                                .id(idx)
                        }
                    }
                    .padding(8)
                }
                .onChange(of: logLines.count) { _ in
                    if let last = logLines.indices.last {
                        proxy.scrollTo(last, anchor: .bottom)
                    }
                }
            }
            .background(Color.black)

            // Controls
            HStack {
                TextField("Filter", text: $filter)
                    .textFieldStyle(.roundedBorder)
                    .font(.caption)

                Button(isStreaming ? "Stop" : "Start") {
                    isStreaming.toggle()
                }
                .tint(isStreaming ? .red : .green)

                Button("Clear") { logLines.removeAll() }
                    .tint(.orange)
            }
            .padding(8)
            .background(.ultraThinMaterial)
        }
        .navigationTitle("System Log")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func logColor(_ line: String) -> Color {
        if line.contains("Error") || line.contains("error") { return .red }
        if line.contains("Warning") || line.contains("warning") { return .yellow }
        if line.contains("Debug") || line.contains("debug") { return .gray }
        return .green
    }
}

// MARK: – Plist Browser

struct ToolboxPlistBrowserView: View {
    @State private var path = "/var/mobile/Library/Preferences"

    let commonPlists = [
        ("/var/mobile/Library/Preferences", "User Preferences"),
        ("/var/preferences", "System Preferences"),
        ("/Library/Preferences", "Library Preferences"),
    ]

    var body: some View {
        List {
            Section("Quick Access") {
                ForEach(commonPlists, id: \.0) { path, label in
                    NavigationLink(destination: ToolboxPlistDirectoryView(path: path)) {
                        Label(label, systemImage: "folder")
                    }
                }
            }

            Section("Go to Path") {
                HStack {
                    TextField("/var/mobile/...", text: $path)
                        .font(.system(.caption, design: .monospaced))
                    NavigationLink(destination: ToolboxPlistDirectoryView(path: path)) {
                        Image(systemName: "arrow.right.circle")
                    }
                }
            }
        }
        .navigationTitle("Plist Browser")
    }
}

struct ToolboxPlistDirectoryView: View {
    let path: String
    @State private var files: [String] = []

    var body: some View {
        List {
            ForEach(files.filter { $0.hasSuffix(".plist") }, id: \.self) { file in
                NavigationLink(destination: PlistEditorView(path: (path as NSString).appendingPathComponent(file))) {
                    Text(file)
                        .font(.system(.caption, design: .monospaced))
                }
            }
        }
        .navigationTitle(URL(fileURLWithPath: path).lastPathComponent)
        .onAppear {
            files = (try? FileManager.default.contentsOfDirectory(atPath: path))?.sorted() ?? []
        }
    }
}

struct ToolboxPlistEditorView: View {
    let path: String
    @State private var content = ""

    var body: some View {
        TextEditor(text: $content)
            .font(.system(.caption, design: .monospaced))
            .navigationTitle(URL(fileURLWithPath: path).lastPathComponent)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Save") {
                    if let data = content.data(using: .utf8) {
                        _ = SandboxEscape.shared.writeFile(data, to: path)
                    }
                }
            }
            .onAppear {
                if let data = SandboxEscape.shared.readFile(at: path) {
                    // Try to pretty-print plist
                    if let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) {
                        if let pretty = try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0) {
                            content = String(data: pretty, encoding: .utf8) ?? ""
                            return
                        }
                    }
                    content = String(data: data, encoding: .utf8) ?? "Binary plist"
                }
            }
    }
}

// MARK: – MobileGestalt Editor

struct MobileGestaltView: View {
    let commonKeys = [
        ("ArtworkDeviceIdiom", "Device Idiom"),
        ("DeviceName", "Device Name"),
        ("DeviceClass", "Device Class"),
        ("HWModelStr", "Hardware Model"),
        ("BuildVersion", "Build Version"),
        ("ArtworkDeviceSubType", "Device Subtype"),
        ("DeviceSupportsAlwaysOnDisplay", "Always-On Display"),
        ("DeviceSupportsTapToWake", "Tap to Wake"),
        ("DeviceSupports3DTouch", "3D Touch / Haptic"),
    ]

    var body: some View {
        List {
            ForEach(commonKeys, id: \.0) { key, label in
                HStack {
                    VStack(alignment: .leading) {
                        Text(label)
                            .font(.subheadline)
                        Text(key)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Text("—")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(.cyan)
                }
            }
        }
        .navigationTitle("MobileGestalt")
    }
}

// MARK: – App Manager

struct AppManagerView: View {
    @State private var apps: [(String, String)] = []

    var body: some View {
        List {
            ForEach(apps, id: \.0) { bundle, name in
                NavigationLink(destination: PlaceholderView(title: name)) {
                    VStack(alignment: .leading) {
                        Text(name)
                            .font(.subheadline)
                        Text(bundle)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Apps")
        .onAppear { loadApps() }
    }

    private func loadApps() {
        // List /var/containers/Bundle/Application/
        let basePath = "/var/containers/Bundle/Application"
        let dirs = SandboxEscape.shared.listDirectory(at: basePath)
        apps = dirs.compactMap { dir in
            let full = (basePath as NSString).appendingPathComponent(dir)
            let contents = SandboxEscape.shared.listDirectory(at: full)
            if let appDir = contents.first(where: { $0.hasSuffix(".app") }) {
                let name = (appDir as NSString).deletingPathExtension
                let plistPath = (full as NSString).appendingPathComponent("\(appDir)/Info.plist")
                if let data = SandboxEscape.shared.readFile(at: plistPath),
                   let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
                   let bundleID = plist["CFBundleIdentifier"] as? String {
                    return (bundleID, name)
                }
                return (dir, name)
            }
            return nil
        }.sorted { $0.1 < $1.1 }
    }
}

// MARK: – OTA Control

struct OTAControlView: View {
    @State private var otaBlocked = false

    var body: some View {
        Form {
            Section {
                Toggle("Block OTA Updates", isOn: $otaBlocked)
                    .tint(.red)
                Text("Writes to disabled.plist via VFS to prevent iOS updates from downloading.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section {
                Button("Apply") {
                    // Write OTA block via disabled.plist + VFS
                }
                .frame(maxWidth: .infinity)
                .tint(.cyan)
            }
        }
        .navigationTitle("OTA Updates")
    }
}
