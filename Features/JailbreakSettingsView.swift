import SwiftUI

struct JailbreakSettingsView: View {
    @StateObject private var jb = JailbreakManager.shared
    @StateObject private var bootstrap = BootstrapInstaller.shared
    @StateObject private var ssh = SSHManager.shared
    @StateObject private var dpkg = DpkgManager.shared

    var body: some View {
        NavigationStack {
            List {
                // Status Section
                Section("Jailbreak Status") {
                    StatusRow(label: "State", value: jb.state.rawValue,
                              color: jb.isJailbroken ? .green : .orange)
                    StatusRow(label: "Root", value: jb.isRoot ? "uid=0" : "mobile",
                              color: jb.isRoot ? .green : .yellow)
                    StatusRow(label: "Sandbox", value: jb.isSandboxEscaped ? "Escaped" : "Sandboxed",
                              color: jb.isSandboxEscaped ? .green : .red)
                    StatusRow(label: "Bootstrap", value: jb.isBootstrapped ? "Installed" : "Not installed",
                              color: jb.isBootstrapped ? .green : .red)
                }

                // Bootstrap Section
                Section("Bootstrap") {
                    if bootstrap.isInstalled {
                        Label("Procursus bootstrap installed", systemImage: "checkmark.circle.fill")
                            .foregroundColor(.green)

                        NavigationLink(destination: BootstrapLogView(bootstrap: bootstrap)) {
                            Label("View Install Log", systemImage: "doc.text")
                        }
                    } else {
                        Button(action: { bootstrap.install() }) {
                            HStack {
                                if bootstrap.isInstalling {
                                    ProgressView()
                                    Text("Installing... \(Int(bootstrap.progress * 100))%")
                                } else {
                                    Label("Install Bootstrap", systemImage: "arrow.down.circle")
                                }
                            }
                        }
                        .disabled(bootstrap.isInstalling)
                    }

                    if !bootstrap.statusMessage.isEmpty {
                        Text(bootstrap.statusMessage)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                // SSH Section
                Section("SSH") {
                    if ssh.isAvailable {
                        Toggle("SSH Server", isOn: Binding(
                            get: { ssh.isRunning },
                            set: { on in
                                if on { ssh.start() } else { ssh.stop() }
                            }
                        ))

                        if ssh.isRunning {
                            HStack {
                                Text("ssh root@\(ssh.ipAddress) -p \(SSHManager.sshPort)")
                                    .font(.system(.caption, design: .monospaced))
                                Spacer()
                                Button(action: {
                                    UIPasteboard.general.string = "ssh root@\(ssh.ipAddress) -p \(SSHManager.sshPort)"
                                }) {
                                    Image(systemName: "doc.on.doc")
                                }
                            }
                            Text("Password: alpine")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    } else {
                        Label("Install openssh package for SSH", systemImage: "terminal")
                            .foregroundColor(.secondary)
                    }
                }

                // Package Manager Section
                Section("Package Manager") {
                    StatusRow(label: "dpkg", value: dpkg.isAvailable ? "Available" : "Not installed",
                              color: dpkg.isAvailable ? .green : .red)

                    if dpkg.isAvailable {
                        let count = dpkg.listInstalled().count
                        StatusRow(label: "Installed Packages", value: "\(count)", color: .primary)
                    }

                    Button(action: { dpkg.refresh(); ssh.refresh() }) {
                        Label("Refresh Status", systemImage: "arrow.clockwise")
                    }
                }

                // Actions
                Section("Actions") {
                    Button(action: { jb.jailbreak() }) {
                        Label("Re-run Jailbreak", systemImage: "arrow.clockwise")
                    }
                    .disabled(jb.state != .complete && jb.state != .failed && jb.state != .idle)

                    Button(role: .destructive, action: { jb.unjailbreak() }) {
                        Label("Remove Jailbreak", systemImage: "trash")
                    }
                }

                // Log
                Section("Jailbreak Log") {
                    ForEach(jb.log.suffix(20), id: \.self) { entry in
                        Text(entry)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Jailbreak")
        }
    }
}

struct StatusRow: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .foregroundColor(color)
                .fontWeight(.medium)
        }
    }
}

struct BootstrapLogView: View {
    @ObservedObject var bootstrap: BootstrapInstaller

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 2) {
                ForEach(Array(bootstrap.log.enumerated()), id: \.offset) { _, entry in
                    Text(entry)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.secondary)
                }
            }
            .padding()
        }
        .navigationTitle("Bootstrap Log")
    }
}
