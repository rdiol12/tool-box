import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var exploit: ExploitManager
    @EnvironmentObject var theme: ThemeManager
    @State private var showResetAlert = false

    var body: some View {
        NavigationStack {
            Form {
                // Exploit section
                Section("Exploit") {
                    HStack {
                        Text("Status")
                        Spacer()
                        HStack(spacing: 6) {
                            Circle()
                                .fill(exploit.isReady ? .green : .red)
                                .frame(width: 8, height: 8)
                            Text(exploit.isReady ? "Active" : "Inactive")
                                .foregroundColor(.secondary)
                        }
                    }

                    HStack {
                        Text("Mode")
                        Spacer()
                        Text("Hybrid (VFS + SBX)")
                            .foregroundColor(.secondary)
                    }

                    if exploit.isReady {
                        Button("Teardown Exploit", role: .destructive) {
                            exploit.teardown()
                        }
                    }
                }

                // Appearance
                Section("Appearance") {
                    Picker("Accent Color", selection: $theme.accentColor) {
                        Text("Cyan").tag(ThemeColor.cyan)
                        Text("Blue").tag(ThemeColor.blue)
                        Text("Purple").tag(ThemeColor.purple)
                        Text("Green").tag(ThemeColor.green)
                        Text("Orange").tag(ThemeColor.orange)
                        Text("Red").tag(ThemeColor.red)
                    }
                }

                // Safety
                Section("Safety") {
                    NavigationLink(destination: SafetyLogView()) {
                        Label("Activity Log", systemImage: "doc.text")
                    }

                    Button("Reset All Tweaks", role: .destructive) {
                        showResetAlert = true
                    }
                }

                // About
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Based on")
                        Spacer()
                        Text("lara-f2 libkrw")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("License")
                        Spacer()
                        Text("AGPL-3.0")
                            .foregroundColor(.secondary)
                    }
                }

                Section("Credits") {
                    Text("lara-f2 — Ping-2o")
                        .font(.caption)
                    Text("Upstream lara — rooootdev & contributors")
                        .font(.caption)
                    Text("Terminus — 0xjohnny, ecc521, forcequit, htrowii")
                        .font(.caption)
                    Text("Cyanide — kolbicz")
                        .font(.caption)
                    Text("Cylinder-Reborn — ryannair05")
                        .font(.caption)
                }
            }
            .navigationTitle("Settings")
            .alert("Reset All Tweaks?", isPresented: $showResetAlert) {
                Button("Reset", role: .destructive) { resetAll() }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This will undo all customizations and respring. Your data won't be affected.")
            }
        }
    }

    private func resetAll() {
        // Remove all tweak plists, restore backups, respring
    }
}

struct SafetyLogView: View {
    var body: some View {
        List {
            Text("All kernel R/W operations are logged here for safety.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .navigationTitle("Activity Log")
    }
}
