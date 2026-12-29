import SwiftUI

struct PersistenceSettingsView: View {
    @ObservedObject private var persistence = TweakPersistence.shared
    @ObservedObject private var daemon = TweakDaemon.shared

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Tweak Persistence", systemImage: "arrow.clockwise.circle")
                        .font(.headline)
                    Text("Automatically restore tweaks after the exploit re-runs. Trust cache entries, SpringBoard tweaks, and daemon state are saved and re-applied on next launch.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            }

            Section("Auto-Restore") {
                Toggle("Auto-inject SpringBoard Tweaks", isOn: Binding(
                    get: { persistence.state.autoInjectEnabled },
                    set: { persistence.setAutoInject($0) }
                ))

                Toggle("Auto-start Daemon", isOn: Binding(
                    get: { persistence.state.daemonWasRunning },
                    set: { persistence.setDaemonRunning($0) }
                ))

                Toggle("Re-inject into Settings.app", isOn: Binding(
                    get: { persistence.state.settingsInjected },
                    set: { persistence.setSettingsInjected($0) }
                ))
            }

            Section("Saved State") {
                LabeledContent("Trusted Dylibs", value: "\(persistence.state.trustedPaths.count)")
                LabeledContent("SpringBoard Tweaks", value: "\(persistence.state.springBoardTweaks.count)")
                LabeledContent("Last Restore") {
                    Text(persistence.restoredCount > 0
                         ? "\(persistence.restoredCount) tweaks restored"
                         : "Not yet")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                if persistence.state.lastExploitTime > 0 {
                    LabeledContent("Last Exploit") {
                        Text(Date(timeIntervalSince1970: persistence.state.lastExploitTime), style: .relative)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }

            Section("Actions") {
                Button(action: { persistence.restoreAfterExploit() }) {
                    Label("Restore Now", systemImage: "arrow.clockwise")
                }
                .tint(.cyan)
                .disabled(!ExploitManager.shared.isReady)

                Button(role: .destructive, action: clearState) {
                    Label("Clear Saved State", systemImage: "trash")
                }
            }

            if !persistence.state.trustedPaths.isEmpty {
                Section("Trusted Dylibs") {
                    ForEach(persistence.state.trustedPaths, id: \.self) { path in
                        Text((path as NSString).lastPathComponent)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                }
            }

            if !persistence.restoreLog.isEmpty {
                Section("Restore Log") {
                    ForEach(persistence.restoreLog.reversed(), id: \.self) { entry in
                        Text(entry)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Persistence")
    }

    private func clearState() {
        persistence.state = .empty
        persistence.save()
    }
}
