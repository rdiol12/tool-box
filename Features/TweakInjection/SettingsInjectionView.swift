import SwiftUI

/// Injects PreferenceLoader into Settings.app so tweak preference panes
/// appear alongside stock settings entries, like a traditional jailbreak.
struct SettingsInjectionView: View {
    @ObservedObject private var persistence = TweakPersistence.shared
    @StateObject private var vm = SettingsInjectionVM()

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "gear")
                            .font(.title2)
                            .foregroundColor(.gray)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Settings.app Integration")
                                .font(.headline)
                            Text("Inject PreferenceLoader into Settings to show tweak preference panes alongside system settings")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(.vertical, 4)
            }

            Section("Status") {
                HStack {
                    Text("Settings.app")
                    Spacer()
                    HStack(spacing: 6) {
                        Circle()
                            .fill(vm.settingsRunning ? .green : .orange)
                            .frame(width: 8, height: 8)
                        Text(vm.settingsRunning ? "Running (PID \(vm.settingsPID))" : "Not running")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                HStack {
                    Text("PreferenceLoader")
                    Spacer()
                    Text(vm.prefLoaderPath ?? "Not found")
                        .font(.caption)
                        .foregroundColor(vm.prefLoaderPath != nil ? .green : .red)
                }

                HStack {
                    Text("Injected")
                    Spacer()
                    Text(persistence.settingsInjectionAvailable ? "Yes" : "No")
                        .font(.caption)
                        .foregroundColor(persistence.settingsInjectionAvailable ? .green : .secondary)
                }

                LabeledContent("Tweak Pref Entries") {
                    Text("\(vm.prefEntryCount)")
                        .font(.caption)
                }
            }

            Section("Actions") {
                Button(action: {
                    persistence.injectIntoSettings()
                    vm.refresh()
                }) {
                    Label("Inject into Settings.app", systemImage: "syringe")
                }
                .tint(.cyan)
                .disabled(!ExploitManager.shared.isReady || !vm.settingsRunning)

                Toggle("Auto-inject on Exploit", isOn: Binding(
                    get: { persistence.state.settingsInjected },
                    set: { persistence.setSettingsInjected($0) }
                ))

                NavigationLink(destination: TweakPreferencesView()) {
                    Label("Built-in Tweak Preferences", systemImage: "slider.horizontal.3")
                        .foregroundColor(.secondary)
                }
            }

            Section("Installed Tweak Preferences") {
                if vm.prefEntries.isEmpty {
                    Text("No tweak preference panes found.\nInstall tweaks with PreferenceLoader plists to see entries here.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    ForEach(vm.prefEntries, id: \.name) { entry in
                        HStack(spacing: 12) {
                            if let iconPath = entry.iconPath, let img = UIImage(contentsOfFile: iconPath) {
                                Image(uiImage: img)
                                    .resizable()
                                    .frame(width: 29, height: 29)
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                            } else {
                                Image(systemName: "puzzlepiece.extension")
                                    .font(.title3)
                                    .frame(width: 29, height: 29)
                                    .foregroundColor(.cyan)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.label)
                                    .font(.body.weight(.medium))
                                if let bundle = entry.bundlePath {
                                    Text((bundle as NSString).lastPathComponent)
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                            Spacer()
                            Image(systemName: persistence.settingsInjectionAvailable
                                  ? "checkmark.circle.fill" : "arrow.right.circle")
                                .foregroundColor(persistence.settingsInjectionAvailable ? .green : .secondary)
                                .font(.caption)
                        }
                    }
                }
            }

            if !persistence.restoreLog.isEmpty {
                Section("Log") {
                    ForEach(persistence.restoreLog.suffix(8).reversed(), id: \.self) { entry in
                        Text(entry)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Settings Integration")
        .onAppear { vm.refresh() }
    }
}

@MainActor
final class SettingsInjectionVM: ObservableObject {
    struct PrefEntry {
        let name: String
        let label: String
        let iconPath: String?
        let bundlePath: String?
    }

    @Published var settingsRunning = false
    @Published var settingsPID: Int32 = 0
    @Published var prefLoaderPath: String?
    @Published var prefEntries: [PrefEntry] = []
    @Published var prefEntryCount = 0

    func refresh() {
        // Check Settings.app
        settingsPID = findPID("Preferences")
        settingsRunning = settingsPID > 0

        // Find PreferenceLoader dylib
        let paths = [
            "/var/jb/Library/MobileSubstrate/DynamicLibraries/PreferenceLoader.dylib",
            "/Library/MobileSubstrate/DynamicLibraries/PreferenceLoader.dylib",
            "/var/jb/Library/TweakInject/PreferenceLoader.dylib",
        ]
        prefLoaderPath = paths.first { FileManager.default.fileExists(atPath: $0) }

        // Load preference entries
        let raw = PreferenceLoader.loadPreferenceEntries() ?? []
        prefEntries = raw.map { obj in
            let e = obj as PLPreferenceEntry
            return PrefEntry(
                name: e.name ?? "",
                label: e.label ?? e.name ?? "Unknown",
                iconPath: e.icon,
                bundlePath: e.bundlePath
            )
        }
        prefEntryCount = prefEntries.count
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
}
