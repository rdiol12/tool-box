import SwiftUI

struct FileManagerView: View {
    @StateObject private var vm = FileManagerVM()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Breadcrumb path bar
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(vm.pathComponents, id: \.self) { component in
                            Button(action: { vm.navigateTo(component: component) }) {
                                Text(component.isEmpty ? "/" : component)
                                    .font(.system(.caption, design: .monospaced))
                                    .foregroundColor(.cyan)
                            }
                            if component != vm.pathComponents.last {
                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                }
                .background(.ultraThinMaterial)

                // File list
                if vm.items.isEmpty {
                    VStack(spacing: 12) {
                        Spacer()
                        Image(systemName: "folder")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)
                        Text(vm.errorMsg ?? "Empty directory")
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                } else {
                    List {
                        ForEach(vm.items) { item in
                            FileRowView(item: item) {
                                if item.isDirectory {
                                    vm.navigate(to: item.path)
                                } else {
                                    vm.selectedFile = item
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Files")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: { vm.navigateUp() }) {
                        Image(systemName: "arrow.up")
                    }
                    .disabled(vm.currentPath == "/")
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button(action: { vm.showBookmarks = true }) {
                        Image(systemName: "bookmark")
                    }
                    Menu {
                        Button("New File", systemImage: "doc.badge.plus") { vm.showNewFile = true }
                        Button("New Folder", systemImage: "folder.badge.plus") { vm.showNewFolder = true }
                        Button("Paste", systemImage: "doc.on.clipboard") { vm.paste() }
                            .disabled(vm.clipboard == nil)
                        Divider()
                        Button("Go to Path...", systemImage: "arrow.right") { vm.showGoTo = true }
                        Button("Search", systemImage: "magnifyingglass") { vm.showSearch = true }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .sheet(item: $vm.selectedFile) { file in
                FileDetailView(file: file)
            }
            .alert("Go to Path", isPresented: $vm.showGoTo) {
                TextField("/var/mobile/...", text: $vm.goToPath)
                Button("Go") { vm.navigate(to: vm.goToPath) }
                Button("Cancel", role: .cancel) { }
            }
            .onAppear { vm.loadDirectory() }
        }
    }
}

// MARK: – File Row

struct FileRowView: View {
    let item: FileItem
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: item.icon)
                    .foregroundColor(item.iconColor)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name)
                        .font(.subheadline)
                        .foregroundColor(.primary)
                        .lineLimit(1)
                    HStack(spacing: 8) {
                        Text(item.sizeString)
                        if let perms = item.permissions {
                            Text(perms)
                                .font(.system(.caption2, design: .monospaced))
                        }
                    }
                    .font(.caption2)
                    .foregroundColor(.secondary)
                }

                Spacer()

                if item.isDirectory {
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .contextMenu {
            Button("Copy Path", systemImage: "doc.on.doc") {
                UIPasteboard.general.string = item.path
            }
            Button("Copy", systemImage: "doc.on.clipboard") { }
            Button("Move", systemImage: "folder") { }
            Divider()
            Button("Delete", systemImage: "trash", role: .destructive) { }
        }
    }
}

// MARK: – File Detail

struct FileDetailView: View {
    let file: FileItem
    @State private var content = ""
    @State private var isHex = false

    var body: some View {
        NavigationStack {
            VStack {
                Picker("Mode", selection: $isHex) {
                    Text("Text").tag(false)
                    Text("Hex").tag(true)
                }
                .pickerStyle(.segmented)
                .padding()

                ScrollView {
                    Text(content)
                        .font(.system(.caption, design: .monospaced))
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .navigationTitle(file.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") { saveFile() }
                }
            }
            .onAppear { loadContent() }
        }
    }

    private func loadContent() {
        guard let data = SandboxEscape.shared.readFile(at: file.path) else {
            content = "⚠ Cannot read file"
            return
        }
        if isHex {
            content = data.map { String(format: "%02X ", $0) }.joined()
        } else {
            content = String(data: data, encoding: .utf8) ?? "Binary file (\(data.count) bytes)"
        }
    }

    private func saveFile() {
        guard let data = content.data(using: .utf8) else { return }
        _ = SandboxEscape.shared.writeFile(data, to: file.path)
    }
}

// MARK: – View Model

class FileManagerVM: ObservableObject {
    @Published var currentPath = "/"
    @Published var items: [FileItem] = []
    @Published var errorMsg: String?
    @Published var selectedFile: FileItem?
    @Published var clipboard: FileItem?
    @Published var showBookmarks = false
    @Published var showNewFile = false
    @Published var showNewFolder = false
    @Published var showGoTo = false
    @Published var showSearch = false
    @Published var goToPath = ""

    var pathComponents: [String] {
        [""] + currentPath.split(separator: "/").map(String.init)
    }

    func loadDirectory() {
        let fm = FileManager.default
        errorMsg = nil
        do {
            let contents = try fm.contentsOfDirectory(atPath: currentPath)
            items = contents.sorted().compactMap { name in
                let full = (currentPath as NSString).appendingPathComponent(name)
                var isDir: ObjCBool = false
                fm.fileExists(atPath: full, isDirectory: &isDir)
                let attrs = try? fm.attributesOfItem(atPath: full)
                let size = attrs?[.size] as? Int64 ?? 0
                let perms = attrs?[.posixPermissions] as? Int
                return FileItem(
                    name: name,
                    path: full,
                    isDirectory: isDir.boolValue,
                    size: size,
                    permissions: perms.map { String(format: "%o", $0) }
                )
            }
        } catch {
            errorMsg = error.localizedDescription
            items = []
        }
    }

    func navigate(to path: String) {
        currentPath = path
        loadDirectory()
    }

    func navigateUp() {
        currentPath = (currentPath as NSString).deletingLastPathComponent
        if currentPath.isEmpty { currentPath = "/" }
        loadDirectory()
    }

    func navigateTo(component: String) {
        if component.isEmpty {
            navigate(to: "/")
        } else if let idx = pathComponents.firstIndex(of: component) {
            let path = "/" + pathComponents[1...idx].joined(separator: "/")
            navigate(to: path)
        }
    }

    func paste() { }
}

// MARK: – Model

struct FileItem: Identifiable {
    let id = UUID()
    let name: String
    let path: String
    let isDirectory: Bool
    let size: Int64
    let permissions: String?

    var sizeString: String {
        if isDirectory { return "—" }
        return ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }

    var icon: String {
        if isDirectory { return "folder.fill" }
        let ext = (name as NSString).pathExtension.lowercased()
        switch ext {
        case "plist": return "doc.text"
        case "json": return "curlybraces"
        case "png", "jpg", "jpeg", "heic": return "photo"
        case "mp4", "mov": return "film"
        case "dylib", "framework": return "shippingbox"
        case "db", "sqlite": return "cylinder"
        case "sh": return "terminal"
        default: return "doc"
        }
    }

    var iconColor: Color {
        if isDirectory { return .cyan }
        let ext = (name as NSString).pathExtension.lowercased()
        switch ext {
        case "plist": return .orange
        case "json": return .yellow
        case "png", "jpg", "jpeg", "heic": return .green
        case "dylib", "framework": return .purple
        default: return .secondary
        }
    }
}
