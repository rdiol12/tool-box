import SwiftUI

/// Browse installed tweak preferences from PreferenceLoader plists.
struct TweakPreferencesView: View {
    @StateObject private var vm = TweakPrefsVM()

    var body: some View {
        List {
            if vm.entries.isEmpty {
                Section {
                    VStack(spacing: 12) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)
                        Text("No Tweak Preferences Found")
                            .font(.headline)
                        Text("Install tweaks with preference bundles to see their settings here.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                }
            } else {
                ForEach(vm.entries) { entry in
                    NavigationLink(destination: TweakPrefDetailView(entry: entry)) {
                        HStack(spacing: 12) {
                            if let iconPath = entry.iconPath, let img = UIImage(contentsOfFile: iconPath) {
                                Image(uiImage: img)
                                    .resizable()
                                    .frame(width: 29, height: 29)
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                            } else {
                                Image(systemName: "gearshape")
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
                        }
                    }
                }
            }
        }
        .navigationTitle("Tweak Preferences")
        .onAppear { vm.load() }
        .refreshable { vm.load() }
    }
}

// MARK: - View Model

@MainActor
final class TweakPrefsVM: ObservableObject {
    struct PrefEntry: Identifiable {
        let id: String
        let label: String
        let iconPath: String?
        let bundlePath: String?
        let plistPath: String
        let identifier: String?
        let detailClass: String?
    }

    @Published var entries: [PrefEntry] = []

    func load() {
        let raw = PreferenceLoader.loadPreferenceEntries() ?? []
        entries = raw.map { obj in
            let e = obj as PLPreferenceEntry
            return PrefEntry(
                id: e.name ?? UUID().uuidString,
                label: e.label ?? e.name ?? "Unknown",
                iconPath: e.icon,
                bundlePath: e.bundlePath,
                plistPath: e.plistPath ?? "",
                identifier: e.entry?["defaults"] as? String ?? e.name,
                detailClass: e.detailControllerClass
            )
        }
    }
}

// MARK: - Detail View (key-value editor)

struct TweakPrefDetailView: View {
    let entry: TweakPrefsVM.PrefEntry
    @State private var prefs: [(String, Any)] = []
    @State private var editedValues: [String: String] = [:]
    @State private var saveResult: String?

    var body: some View {
        List {
            Section("Info") {
                LabeledContent("Identifier", value: entry.identifier ?? "—")
                if let bundle = entry.bundlePath {
                    LabeledContent("Bundle", value: (bundle as NSString).lastPathComponent)
                }
                LabeledContent("Plist", value: (entry.plistPath as NSString).lastPathComponent)
            }

            Section("Preferences") {
                if prefs.isEmpty {
                    Text("No saved preferences")
                        .foregroundColor(.secondary)
                        .font(.caption)
                } else {
                    ForEach(prefs, id: \.0) { key, value in
                        prefRow(key: key, value: value)
                    }
                }
            }

            if !editedValues.isEmpty {
                Section {
                    Button("Save Changes") { save() }
                        .tint(.cyan)
                    if let result = saveResult {
                        Text(result)
                            .font(.caption)
                            .foregroundColor(result.contains("✓") ? .green : .red)
                    }
                }
            }
        }
        .navigationTitle(entry.label)
        .onAppear { loadPrefs() }
    }

    @ViewBuilder
    private func prefRow(key: String, value: Any) -> some View {
        HStack {
            Text(key)
                .font(.subheadline.weight(.medium))
            Spacer()
            if let boolVal = value as? Bool {
                Toggle("", isOn: Binding(
                    get: { editedValues[key].flatMap { $0 == "true" } ?? boolVal },
                    set: { editedValues[key] = String($0) }
                ))
                .labelsHidden()
            } else {
                let stringVal = "\(value)"
                TextField(stringVal, text: Binding(
                    get: { editedValues[key] ?? stringVal },
                    set: { editedValues[key] = $0 }
                ))
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.trailing)
            }
        }
    }

    private func loadPrefs() {
        guard let identifier = entry.identifier else { return }
        if let dict = PreferenceLoader.preferences(forIdentifier: identifier) as? [String: Any] {
            prefs = dict.sorted { $0.key < $1.key }
        }
    }

    private func save() {
        guard let identifier = entry.identifier, !editedValues.isEmpty else { return }
        var current = (PreferenceLoader.preferences(forIdentifier: identifier) as? [String: Any]) ?? [:]
        for (key, value) in editedValues {
            if value == "true" || value == "false" {
                current[key] = value == "true"
            } else if let num = Double(value) {
                current[key] = num
            } else {
                current[key] = value
            }
        }
        let ok = PreferenceLoader.setPreferences(current as NSDictionary, forIdentifier: identifier)
        saveResult = ok ? "✓ Saved" : "✗ Failed"
        editedValues = [:]
        loadPrefs()
    }
}
