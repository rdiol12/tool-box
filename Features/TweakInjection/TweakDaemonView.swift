import SwiftUI

struct TweakDaemonView: View {
    @ObservedObject var daemon = TweakDaemon.shared

    var body: some View {
        List {
            Section {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Auto-Injection Daemon")
                            .font(.headline)
                        Text(daemon.isRunning ? "Monitoring new processes" : "Stopped")
                            .font(.caption)
                            .foregroundColor(daemon.isRunning ? .green : .secondary)
                    }
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { daemon.isRunning },
                        set: { $0 ? daemon.start() : daemon.stop() }
                    ))
                    .labelsHidden()
                }
            }

            Section("Statistics") {
                LabeledContent("Tweaks Injected", value: "\(daemon.injectedCount)")
                LabeledContent("Failed", value: "\(daemon.failedCount)")
                if !daemon.lastInjection.isEmpty {
                    LabeledContent("Last Injection") {
                        Text(daemon.lastInjection)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }

            if !daemon.watchedProcesses.isEmpty {
                Section("Recent Injections") {
                    ForEach(daemon.watchedProcesses.prefix(20)) { proc in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(proc.name)
                                    .font(.subheadline.weight(.medium))
                                Spacer()
                                Text("PID \(proc.id)")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            if let bid = proc.bundleID {
                                Text(bid)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            Text(proc.tweaksInjected.joined(separator: ", "))
                                .font(.caption)
                                .foregroundColor(.cyan)
                            Text(proc.timestamp, style: .relative)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }

            Section {
                Button(action: { daemon.reloadFilters() }) {
                    Label("Reload Tweak Filters", systemImage: "arrow.clockwise")
                }
                .disabled(!daemon.isRunning)
            }
        }
        .navigationTitle("Tweak Daemon")
    }
}
