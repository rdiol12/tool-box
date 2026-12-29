import SwiftUI

struct HostsEditorView: View {
    @StateObject private var vm = HostsEditorVM()

    var body: some View {
        VStack(spacing: 0) {
            // Stats bar
            HStack {
                Label("\(vm.entries.count) rules", systemImage: "line.3.horizontal.decrease")
                Spacer()
                Label("\(vm.blockedCount) blocked", systemImage: "shield.checkered")
                    .foregroundColor(.green)
            }
            .font(.caption)
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial)

            List {
                // Quick block lists
                Section("Block Lists") {
                    ForEach(vm.blockLists) { list in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(list.name)
                                    .font(.subheadline.weight(.medium))
                                Text("\(list.count) domains")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { list.enabled },
                                set: { _ in vm.toggleList(list) }
                            ))
                            .tint(.cyan)
                        }
                    }
                }

                // Custom entries
                Section("Custom Rules") {
                    ForEach(vm.customEntries) { entry in
                        HStack {
                            Text(entry.domain)
                                .font(.system(.caption, design: .monospaced))
                            Spacer()
                            Text(entry.ip)
                                .font(.system(.caption2, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                    }
                    .onDelete { vm.deleteEntries(at: $0) }

                    Button(action: { vm.showAddRule = true }) {
                        Label("Add Rule", systemImage: "plus")
                    }
                }

                // Raw editor
                Section {
                    NavigationLink(destination: RawHostsEditor(text: $vm.rawText)) {
                        Label("Edit Raw /etc/hosts", systemImage: "doc.text")
                    }
                }

                // Apply
                Section {
                    Button(action: { vm.apply() }) {
                        HStack {
                            Spacer()
                            Label(vm.applied ? "Applied ✓" : "Apply Changes", systemImage: "checkmark.circle")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .tint(vm.applied ? .green : .cyan)
                }
            }
        }
        .navigationTitle("Hosts / Ad Block")
        .alert("Add Rule", isPresented: $vm.showAddRule) {
            TextField("Domain (e.g. ads.example.com)", text: $vm.newDomain)
            TextField("IP (default: 0.0.0.0)", text: $vm.newIP)
            Button("Add") { vm.addCustomEntry() }
            Button("Cancel", role: .cancel) { }
        }
        .onAppear { vm.load() }
    }
}

struct RawHostsEditor: View {
    @Binding var text: String

    var body: some View {
        TextEditor(text: $text)
            .font(.system(.caption, design: .monospaced))
            .navigationTitle("/etc/hosts")
    }
}

// MARK: – View Model

class HostsEditorVM: ObservableObject {
    @Published var entries: [HostEntry] = []
    @Published var customEntries: [HostEntry] = []
    @Published var blockLists: [BlockList] = []
    @Published var rawText = ""
    @Published var showAddRule = false
    @Published var newDomain = ""
    @Published var newIP = "0.0.0.0"
    @Published var applied = false

    var blockedCount: Int { entries.filter { $0.ip == "0.0.0.0" || $0.ip == "127.0.0.1" }.count }

    struct HostEntry: Identifiable {
        let id = UUID()
        let ip: String
        let domain: String
    }

    struct BlockList: Identifiable {
        let id = UUID()
        let name: String
        let url: String
        var count: Int
        var enabled: Bool
    }

    func load() {
        // Read /etc/hosts via VFS
        let hostsPath = "/etc/hosts"
        if let data = SandboxEscape.shared.readFile(at: hostsPath),
           let content = String(data: data, encoding: .utf8) {
            rawText = content
            parseEntries(content)
        }

        // Preset block lists
        blockLists = [
            BlockList(name: "Steven Black's Hosts", url: "https://raw.githubusercontent.com/StevenBlack/hosts/master/hosts", count: 85000, enabled: false),
            BlockList(name: "AdAway Default", url: "https://adaway.org/hosts.txt", count: 400, enabled: false),
            BlockList(name: "Dan Pollock's Hosts", url: "https://someonewhocares.org/hosts/hosts", count: 14000, enabled: false),
            BlockList(name: "OISD Small", url: "https://small.oisd.nl/", count: 50000, enabled: false),
        ]
    }

    func parseEntries(_ content: String) {
        entries = content
            .components(separatedBy: .newlines)
            .filter { !$0.hasPrefix("#") && !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            .compactMap { line in
                let parts = line.split(separator: " ", maxSplits: 1).map(String.init)
                guard parts.count == 2 else { return nil as HostEntry? }
                guard parts.count == 2 else { return nil }; return HostEntry(ip: parts[0], domain: parts[1].trimmingCharacters(in: .whitespaces))
            }
    }

    func addCustomEntry() {
        let ip = newIP.isEmpty ? "0.0.0.0" : newIP
        customEntries.append(HostEntry(ip: ip, domain: newDomain))
        rawText += "\n\(ip) \(newDomain)"
        newDomain = ""
        newIP = "0.0.0.0"
        applied = false
    }

    func deleteEntries(at offsets: IndexSet) {
        customEntries.remove(atOffsets: offsets)
        applied = false
    }

    func toggleList(_ list: BlockList) {
        if let idx = blockLists.firstIndex(where: { $0.id == list.id }) {
            blockLists[idx].enabled.toggle()
            applied = false
        }
    }

    func apply() {
        // Write merged hosts file via VFS
        let data = rawText.data(using: .utf8) ?? Data()
        if SandboxEscape.shared.writeFile(data, to: "/etc/hosts") {
            applied = true
            lara_flush_cfprefsd()
        }
    }
}
