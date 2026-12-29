import SwiftUI

struct PackageManagerView: View {
    @StateObject private var pm = PackageManagerVM()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("Search packages...", text: $pm.searchText)
                        .autocapitalization(.none)
                }
                .padding(10)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .padding(.horizontal)
                .padding(.top, 8)

                // Tab picker
                Picker("View", selection: $pm.currentTab) {
                    Text("Sources").tag(PMTab.sources)
                    Text("Browse").tag(PMTab.browse)
                    Text("Installed").tag(PMTab.installed)
                    Text("Updates").tag(PMTab.updates)
                }
                .pickerStyle(.segmented)
                .padding()

                // Content
                switch pm.currentTab {
                case .sources:
                    SourcesListView(pm: pm)
                case .browse:
                    BrowsePackagesView(pm: pm)
                case .installed:
                    InstalledPackagesView(pm: pm)
                case .updates:
                    UpdatesView(pm: pm)
                }
            }
            .navigationTitle("Packages")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if pm.isRefreshing {
                        ProgressView()
                    } else {
                        Button(action: { pm.refreshAllSources() }) {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    if !pm.queue.isEmpty {
                        NavigationLink(destination: QueueView(pm: pm)) {
                            HStack(spacing: 4) {
                                Image(systemName: "tray.full")
                                Text("\(pm.queue.count)")
                            }
                            .foregroundColor(.cyan)
                        }
                    }
                }
            }
            .onAppear { pm.loadSources() }
        }
    }
}

// MARK: – Sources List

struct SourcesListView: View {
    @ObservedObject var pm: PackageManagerVM
    @State private var showAddSource = false
    @State private var newSourceURL = ""

    var body: some View {
        List {
            ForEach(pm.sources) { source in
                NavigationLink(destination: SourceDetailView(source: source, pm: pm)) {
                    HStack(spacing: 12) {
                        AsyncImage(url: URL(string: source.iconURL ?? "")) { img in
                            img.resizable().scaledToFit()
                        } placeholder: {
                            Image(systemName: "shippingbox")
                                .foregroundColor(.cyan)
                        }
                        .frame(width: 36, height: 36)
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(source.name)
                                .font(.subheadline.weight(.medium))
                            Text(source.url)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                            Text("\(source.packageCount) packages")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .onDelete { pm.deleteSources(at: $0) }
        }
        .overlay {
            if pm.sources.isEmpty {
                VStack {
                    Text("No sources added")
                        .foregroundColor(.secondary)
                    Text("Add a repo to get started")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .bottomBar) {
                Button(action: { showAddSource = true }) {
                    Label("Add Source", systemImage: "plus")
                }
            }
        }
        .alert("Add Source", isPresented: $showAddSource) {
            TextField("https://repo.example.com/", text: $newSourceURL)
                .autocapitalization(.none)
            Button("Add") {
                pm.addSource(url: newSourceURL)
                newSourceURL = ""
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Enter a Cydia/Sileo/Zebra repository URL")
        }
        .sheet(isPresented: $pm.showDefaultRepos) {
            DefaultReposSheet(pm: pm)
        }
    }
}

// MARK: – Default Repos Sheet

struct DefaultReposSheet: View {
    @ObservedObject var pm: PackageManagerVM
    @Environment(\.dismiss) var dismiss

    let defaultRepos: [(String, String, String)] = [
        ("BigBoss", "http://apt.thebigboss.org/repofiles/cydia/", "Largest community repo"),
        ("Chariz", "https://repo.chariz.com/", "Modern tweaks & themes"),
        ("Havoc", "https://havoc.app/", "Popular tweak repository"),
        ("Packix", "https://repo.packix.com/", "Tweaks & themes marketplace"),
        ("Dynastic", "https://repo.dynastic.co/", "Quality tweaks"),
        ("SparkDev", "https://sparkdev.me/", "SparkDev tweaks"),
        ("Elucubratus", "https://apt.bingner.com/", "Bootstrap & base packages"),
        ("ProcursusTeam", "https://apt.procurs.us/", "Procursus bootstrap"),
    ]

    var body: some View {
        NavigationStack {
            List {
                ForEach(defaultRepos, id: \.0) { name, url, desc in
                    Button(action: { pm.addSource(url: url) }) {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(name)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundColor(.primary)
                                Text(desc)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            if pm.sources.contains(where: { $0.url == url }) {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.green)
                            } else {
                                Image(systemName: "plus.circle")
                                    .foregroundColor(.cyan)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Popular Sources")
            .toolbar {
                Button("Done") { dismiss() }
            }
        }
    }
}

// MARK: – Source Detail

struct SourceDetailView: View {
    let source: PMRepoSource
    @ObservedObject var pm: PackageManagerVM

    var packages: [Package] {
        let pkgs = pm.packages.filter { $0.sourceURL == source.url }
        if pm.searchText.isEmpty { return pkgs }
        return pkgs.filter {
            $0.name.localizedCaseInsensitiveContains(pm.searchText) ||
            $0.id.localizedCaseInsensitiveContains(pm.searchText)
        }
    }

    var body: some View {
        List {
            Section {
                ForEach(["Tweaks", "Themes", "Utilities", "Development"], id: \.self) { cat in
                    let count = packages.filter { $0.section == cat }.count
                    if count > 0 {
                        NavigationLink(destination: CategoryPackagesView(
                            category: cat,
                            packages: packages.filter { $0.section == cat },
                            pm: pm
                        )) {
                            HStack {
                                Text(cat)
                                Spacer()
                                Text("\(count)")
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }

            Section("All Packages (\(packages.count))") {
                ForEach(packages) { pkg in
                    PackageRow(package: pkg, pm: pm)
                }
            }
        }
        .navigationTitle(source.name)
    }
}

// MARK: – Browse All Packages

struct BrowsePackagesView: View {
    @ObservedObject var pm: PackageManagerVM

    var filtered: [Package] {
        if pm.searchText.isEmpty { return pm.packages }
        return pm.packages.filter {
            $0.name.localizedCaseInsensitiveContains(pm.searchText) ||
            $0.id.localizedCaseInsensitiveContains(pm.searchText) ||
            $0.description.localizedCaseInsensitiveContains(pm.searchText)
        }
    }

    var body: some View {
        List {
            ForEach(filtered) { pkg in
                PackageRow(package: pkg, pm: pm)
            }
        }
    }
}

// MARK: – Category Packages

struct CategoryPackagesView: View {
    let category: String
    let packages: [Package]
    @ObservedObject var pm: PackageManagerVM

    var body: some View {
        List {
            ForEach(packages) { pkg in
                PackageRow(package: pkg, pm: pm)
            }
        }
        .navigationTitle(category)
    }
}

// MARK: – Installed

struct InstalledPackagesView: View {
    @ObservedObject var pm: PackageManagerVM

    var body: some View {
        List {
            ForEach(pm.installedPackages) { pkg in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(pkg.name)
                            .font(.subheadline.weight(.medium))
                        Text("\(pkg.id) • \(pkg.version)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Button("Remove") {
                        pm.queueRemove(pkg)
                    }
                    .font(.caption)
                    .foregroundColor(.red)
                }
            }
        }
        .overlay {
            if pm.installedPackages.isEmpty {
                Text("No packages installed")
                    .foregroundColor(.secondary)
            }
        }
    }
}

// MARK: – Updates

struct UpdatesView: View {
    @ObservedObject var pm: PackageManagerVM

    var body: some View {
        List {
            if !pm.availableUpdates.isEmpty {
                Section {
                    Button("Update All (\(pm.availableUpdates.count))") {
                        for pkg in pm.availableUpdates {
                            pm.queueInstall(pkg)
                        }
                    }
                    .foregroundColor(.cyan)
                }
            }

            ForEach(pm.availableUpdates) { pkg in
                PackageRow(package: pkg, pm: pm)
            }
        }
        .overlay {
            if pm.availableUpdates.isEmpty {
                Text("Everything up to date")
                    .foregroundColor(.secondary)
            }
        }
    }
}

// MARK: – Package Row

struct PackageRow: View {
    let package: Package
    @ObservedObject var pm: PackageManagerVM

    var isInstalled: Bool {
        pm.installedPackages.contains(where: { $0.id == package.id })
    }

    var isQueued: Bool {
        pm.queue.contains(where: { $0.package.id == package.id })
    }

    var body: some View {
        NavigationLink(destination: PackageDetailView(package: package, pm: pm)) {
            HStack(spacing: 12) {
                AsyncImage(url: URL(string: package.iconURL ?? "")) { img in
                    img.resizable().scaledToFit()
                } placeholder: {
                    Image(systemName: "shippingbox.fill")
                        .foregroundColor(.cyan)
                }
                .frame(width: 40, height: 40)
                .clipShape(RoundedRectangle(cornerRadius: 9))

                VStack(alignment: .leading, spacing: 2) {
                    Text(package.name)
                        .font(.subheadline.weight(.medium))
                    Text(package.shortDescription)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                    Text("\(package.version) • \(package.author)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }

                Spacer()

                if isInstalled {
                    Text("Installed")
                        .font(.caption2)
                        .foregroundColor(.green)
                } else if isQueued {
                    Text("Queued")
                        .font(.caption2)
                        .foregroundColor(.orange)
                }
            }
        }
    }
}

// MARK: – Package Detail

struct PackageDetailView: View {
    let package: Package
    @ObservedObject var pm: PackageManagerVM

    var isInstalled: Bool {
        pm.installedPackages.contains(where: { $0.id == package.id })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Header
                HStack(spacing: 16) {
                    AsyncImage(url: URL(string: package.iconURL ?? "")) { img in
                        img.resizable().scaledToFit()
                    } placeholder: {
                        Image(systemName: "shippingbox.fill")
                            .font(.largeTitle)
                            .foregroundColor(.cyan)
                    }
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(package.name)
                            .font(.title2.weight(.bold))
                        Text(package.author)
                            .foregroundColor(.secondary)
                        Text(package.version)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                // Action button
                Button(action: {
                    if isInstalled {
                        pm.queueRemove(package)
                    } else {
                        pm.queueInstall(package)
                    }
                }) {
                    HStack {
                        Spacer()
                        Text(isInstalled ? "Remove" : "Install")
                            .fontWeight(.semibold)
                        Spacer()
                    }
                    .frame(height: 44)
                }
                .buttonStyle(GlowButtonStyle(color: isInstalled ? .red : .cyan))

                // Info
                VStack(alignment: .leading, spacing: 8) {
                    Text("Description")
                        .font(.headline)
                    Text(package.description)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                // Details grid
                VStack(spacing: 8) {
                    DetailRow(label: "Package ID", value: package.id)
                    DetailRow(label: "Section", value: package.section)
                    DetailRow(label: "Size", value: package.sizeString)
                    DetailRow(label: "Source", value: package.sourceURL)
                    if !package.depends.isEmpty {
                        DetailRow(label: "Depends", value: package.depends)
                    }
                    if !package.conflicts.isEmpty {
                        DetailRow(label: "Conflicts", value: package.conflicts)
                    }
                }
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct DetailRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 80, alignment: .leading)
            Text(value)
                .font(.caption)
                .foregroundColor(.primary)
        }
    }
}

// MARK: – Queue View

struct QueueView: View {
    @ObservedObject var pm: PackageManagerVM

    var body: some View {
        List {
            ForEach(pm.queue) { item in
                HStack {
                    Image(systemName: item.action == .install ? "arrow.down.circle" : "trash.circle")
                        .foregroundColor(item.action == .install ? .cyan : .red)
                    VStack(alignment: .leading) {
                        Text(item.package.name)
                            .font(.subheadline.weight(.medium))
                        Text(item.action == .install ? "Install \(item.package.version)" : "Remove")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .onDelete { pm.removeFromQueue(at: $0) }

            Section {
                Button(action: { pm.processQueue() }) {
                    HStack {
                        Spacer()
                        if pm.isProcessing {
                            ProgressView()
                            Text("Processing...")
                        } else {
                            Label("Confirm", systemImage: "checkmark.circle")
                                .fontWeight(.semibold)
                        }
                        Spacer()
                    }
                }
                .tint(.cyan)
                .disabled(pm.isProcessing)
            }
        }
        .navigationTitle("Queue (\(pm.queue.count))")
    }
}

// MARK: – Tab Enum

enum PMTab {
    case sources, browse, installed, updates
}

// MARK: – Models

struct PMRepoSource: Identifiable {
    let id = UUID()
    var name: String
    var url: String
    var iconURL: String?
    var packageCount: Int = 0
}

struct Package: Identifiable {
    let id: String
    let name: String
    let version: String
    let author: String
    let description: String
    var shortDescription: String { String(description.prefix(80)) }
    let section: String
    let size: Int64
    var sizeString: String { ByteCountFormatter.string(fromByteCount: size, countStyle: .file) }
    let iconURL: String?
    let sourceURL: String
    var depends: String = ""
    var conflicts: String = ""
}

struct QueueItem: Identifiable {
    let id = UUID()
    let package: Package
    let action: QueueAction
}

enum QueueAction {
    case install, remove
}

// MARK: – View Model

class PackageManagerVM: ObservableObject {
    @Published var currentTab = PMTab.sources
    @Published var searchText = ""
    @Published var sources: [PMRepoSource] = []
    @Published var packages: [Package] = []
    @Published var installedPackages: [Package] = []
    @Published var availableUpdates: [Package] = []
    @Published var queue: [QueueItem] = []
    @Published var isRefreshing = false
    @Published var isProcessing = false
    @Published var showDefaultRepos = false

    func loadSources() {
        // Load saved sources from UserDefaults
    }

    func addSource(url: String) {
        let source = PMRepoSource(name: URL(string: url)?.host ?? url, url: url)
        sources.append(source)
    }

    func deleteSources(at offsets: IndexSet) {
        sources.remove(atOffsets: offsets)
    }

    func refreshAllSources() {
        isRefreshing = true
        DispatchQueue.global(qos: .userInitiated).async {
            // Try apt update first if available
            if DpkgManager.shared.isAvailable {
                let result = DpkgManager.shared.aptUpdate()
                NSLog("[PM] apt update: %@", result.output)
            }

            // Fetch Packages files from each source
            var allPackages: [Package] = []
            for source in self.sources {
                guard let url = URL(string: source.url + "/Packages") else { continue }
                guard let data = try? Data(contentsOf: url),
                      let text = String(data: data, encoding: .utf8) else { continue }
                let parsed = self.parsePackagesFile(text, sourceURL: source.url)
                allPackages.append(contentsOf: parsed)
            }

            DispatchQueue.main.async {
                self.packages = allPackages
                self.isRefreshing = false
                self.loadInstalledPackages()
            }
        }
    }

    private func parsePackagesFile(_ text: String, sourceURL: String) -> [Package] {
        var packages: [Package] = []
        let blocks = text.components(separatedBy: "\n\n")
        for block in blocks {
            var fields: [String: String] = [:]
            var currentKey = ""
            for line in block.components(separatedBy: "\n") {
                if line.hasPrefix(" ") {
                    fields[currentKey, default: ""] += " " + line.trimmingCharacters(in: .whitespaces)
                } else if let colon = line.firstIndex(of: ":") {
                    currentKey = String(line[line.startIndex..<colon])
                    fields[currentKey] = String(line[line.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
                }
            }
            guard let id = fields["Package"], !id.isEmpty else { continue }
            packages.append(Package(
                id: id,
                name: fields["Name"] ?? id,
                version: fields["Version"] ?? "1.0",
                author: fields["Author"] ?? fields["Maintainer"] ?? "",
                description: fields["Description"] ?? "",
                section: fields["Section"] ?? "Other",
                size: Int64(fields["Size"] ?? "0") ?? 0,
                iconURL: fields["Icon"],
                sourceURL: sourceURL,
                depends: fields["Depends"] ?? "",
                conflicts: fields["Conflicts"] ?? ""
            ))
        }
        return packages
    }

    func queueInstall(_ package: Package) {
        queue.append(QueueItem(package: package, action: .install))
    }

    func queueRemove(_ package: Package) {
        queue.append(QueueItem(package: package, action: .remove))
    }

    func removeFromQueue(at offsets: IndexSet) {
        queue.remove(atOffsets: offsets)
    }

    func processQueue() {
        isProcessing = true
        DispatchQueue.global(qos: .userInitiated).async {
            let dpkg = DpkgManager.shared
            for item in self.queue {
                switch item.action {
                case .install:
                    // Download .deb from source
                    if let url = URL(string: item.package.sourceURL + "/" + item.package.id + "_" + item.package.version + "_iphoneos-arm64.deb"),
                       let data = try? Data(contentsOf: url) {
                        let debPath = "/var/tmp/" + item.package.id + ".deb"
                        try? data.write(to: URL(fileURLWithPath: debPath))
                        let result = dpkg.installDeb(at: debPath)
                        NSLog("[PM] install %@: %@", item.package.id, result.output)
                        // Trust any new dylibs
                        trust_directory("/var/jb/Library/MobileSubstrate/DynamicLibraries")
                        trust_directory("/var/jb/Library/TweakInject")
                    }
                case .remove:
                    let result = dpkg.removePkg(item.package.id)
                    NSLog("[PM] remove %@: %@", item.package.id, result.output)
                }
            }
            DispatchQueue.main.async {
                self.isProcessing = false
                self.queue.removeAll()
                self.loadInstalledPackages()
            }
        }
    }

    func loadInstalledPackages() {
        let installed = DpkgManager.shared.listInstalled()
        installedPackages = installed.map { pkg in
            Package(id: pkg.id, name: pkg.name, version: pkg.version,
                    author: pkg.author, description: pkg.description,
                    section: pkg.section, size: pkg.size * 1024,
                    iconURL: nil, sourceURL: "", depends: pkg.depends)
        }
    }
}
