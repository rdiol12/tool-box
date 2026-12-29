import SwiftUI

struct SafeModeView: View {
    @ObservedObject private var safeMode = SafeMode.shared
    @ObservedObject private var monitor = RespringMonitor.shared

    var body: some View {
        List {
            if safeMode.isActive {
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "exclamationmark.shield.fill")
                            .font(.largeTitle)
                            .foregroundColor(.orange)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Safe Mode Active")
                                .font(.headline)
                                .foregroundColor(.orange)
                            Text("All tweak injection is disabled. SpringBoard crashed repeatedly. Identify the bad tweak below and disable it, then exit Safe Mode.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 8)
                }

                Section("Actions") {
                    Button(action: { safeMode.deactivate() }) {
                        Label("Exit Safe Mode", systemImage: "checkmark.shield")
                    }
                    .tint(.green)

                    NavigationLink(destination: TweakSettingsView()) {
                        Label("Manage Tweaks", systemImage: "slider.horizontal.3")
                    }
                }
            } else {
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "checkmark.shield.fill")
                            .font(.title)
                            .foregroundColor(.green)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Normal Mode")
                                .font(.headline)
                            Text("Tweak injection is active. Safe Mode will activate automatically if SpringBoard crashes 3 times within 2 minutes.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            Section("Status") {
                LabeledContent("Mode") {
                    Text(safeMode.isActive ? "Safe Mode" : "Normal")
                        .foregroundColor(safeMode.isActive ? .orange : .green)
                        .font(.caption.weight(.semibold))
                }
                LabeledContent("Crash Counter") {
                    Text("\(safeMode.crashCount) / 3")
                        .font(.caption)
                }
                LabeledContent("Respring Monitor") {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(monitor.isMonitoring ? .green : .secondary)
                            .frame(width: 8, height: 8)
                        Text(monitor.isMonitoring ? "Active" : "Stopped")
                            .font(.caption)
                    }
                }
                LabeledContent("Resprings Detected") {
                    Text("\(monitor.respringCount)")
                        .font(.caption)
                }
                if let last = monitor.lastRespringDate {
                    LabeledContent("Last Respring") {
                        Text(last, style: .relative)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }

            Section("Monitor Controls") {
                Toggle("Respring Monitor", isOn: Binding(
                    get: { monitor.isMonitoring },
                    set: { $0 ? monitor.start() : monitor.stop() }
                ))

                if safeMode.isActive {
                    Button(role: .destructive, action: {
                        safeMode.deactivate()
                    }) {
                        Label("Force Exit Safe Mode", systemImage: "exclamationmark.triangle")
                    }
                } else {
                    Button(action: {
                        safeMode.activate()
                    }) {
                        Label("Enter Safe Mode (Test)", systemImage: "shield.slash")
                    }
                    .tint(.orange)
                }
            }

            if !monitor.log.isEmpty {
                Section("Monitor Log") {
                    ForEach(monitor.log.suffix(15).reversed(), id: \.self) { entry in
                        Text(entry)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Safe Mode")
    }
}
