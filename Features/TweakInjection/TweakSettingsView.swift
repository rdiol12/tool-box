import SwiftUI
import UIKit

// MARK: - Main Tweak Settings List (like Settings.app "Tweaks" section)

struct TweakSettingsView: View {
    @StateObject private var vm = TweakSettingsVM()
    @ObservedObject private var safeMode = SafeMode.shared
    @State private var searchText = ""

    private var filtered: [TweakSettingsVM.TweakEntry] {
        guard !searchText.isEmpty else { return vm.entries }
        let q = searchText.lowercased()
        return vm.entries.filter {
            $0.label.lowercased().contains(q) || $0.identifier.lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if safeMode.isActive {
                    Section {
                        HStack(spacing: 10) {
                            Image(systemName: "exclamationmark.shield.fill")
                                .foregroundColor(.orange)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Safe Mode Active")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(.orange)
                                Text("Tweak injection disabled due to repeated crashes")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Button("Exit") { safeMode.deactivate() }
                                .buttonStyle(.borderedProminent)
                                .tint(.orange)
                                .controlSize(.small)
                        }
                    }
                }

                if vm.entries.isEmpty {
                    Section {
                        VStack(spacing: 16) {
                            Image(systemName: "puzzlepiece.extension")
                                .font(.system(size: 44))
                                .foregroundColor(.secondary)
                            Text("No Tweak Preferences")
                                .font(.title3.weight(.semibold))
                            Text("Install tweaks that include preference bundles to configure them here.")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                    }
                } else {
                    ForEach(filtered) { entry in
                        NavigationLink(destination: TweakPrefPage(entry: entry)) {
                            tweakRow(entry)
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search tweaks")
            .navigationTitle("Tweak Settings")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { vm.reload() }) {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
            .onAppear { vm.reload() }
            .refreshable { vm.reload() }
        }
    }

    @ViewBuilder
    private func tweakRow(_ entry: TweakSettingsVM.TweakEntry) -> some View {
        HStack(spacing: 14) {
            if let img = entry.icon {
                Image(uiImage: img)
                    .resizable()
                    .frame(width: 29, height: 29)
                    .clipShape(RoundedRectangle(cornerRadius: 6.5))
            } else {
                RoundedRectangle(cornerRadius: 6.5)
                    .fill(Color.cyan.opacity(0.15))
                    .frame(width: 29, height: 29)
                    .overlay(
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 14))
                            .foregroundColor(.cyan)
                    )
            }
            Text(entry.label)
                .font(.body)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - View Model

@MainActor
final class TweakSettingsVM: ObservableObject {
    struct TweakEntry: Identifiable {
        let id: String
        let label: String
        let identifier: String
        let icon: UIImage?
        let bundlePath: String?
        let plistPath: String
        let specifiers: [[String: Any]]
    }

    @Published var entries: [TweakEntry] = []

    func reload() {
        let raw = PreferenceLoader.loadPreferenceEntries()
        entries = raw.compactMap { obj -> TweakEntry? in
            let e = obj as PLPreferenceEntry
            guard let name = e.name else { return nil }

            // Load the icon
            var icon: UIImage?
            if let iconName = e.icon {
                // Try loading from bundle
                if let bundlePath = e.bundlePath {
                    let bundle = Bundle(path: bundlePath)
                    icon = UIImage(named: iconName, in: bundle, compatibleWith: nil)
                        ?? UIImage(contentsOfFile: (bundlePath as NSString).appendingPathComponent(iconName))
                        ?? UIImage(contentsOfFile: (bundlePath as NSString).appendingPathComponent(iconName + "@2x.png"))
                }
                // Try as absolute path
                if icon == nil { icon = UIImage(contentsOfFile: iconName) }
            }

            // Load specifiers from the plist entry
            var specifiers: [[String: Any]] = []
            if let entryDict = e.entry {
                // The plist itself may contain inline specifiers
                if let specs = entryDict["items"] as? [[String: Any]] {
                    specifiers = specs
                }
            }
            // Also try loading from the bundle's Root.plist
            if specifiers.isEmpty, let bundlePath = e.bundlePath {
                let rootPlist = (bundlePath as NSString).appendingPathComponent("Root.plist")
                if let data = try? Data(contentsOf: URL(fileURLWithPath: rootPlist)),
                   let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
                   let items = plist["items"] as? [[String: Any]] {
                    specifiers = items
                }
            }

            let identifier = (e.entry?["defaults"] as? String) ?? name

            return TweakEntry(
                id: name,
                label: e.label ?? name,
                identifier: identifier,
                icon: icon,
                bundlePath: e.bundlePath,
                plistPath: e.plistPath ?? "",
                specifiers: specifiers
            )
        }
        .sorted { $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending }
    }
}

// MARK: - Individual Tweak Preference Page

struct TweakPrefPage: View {
    let entry: TweakSettingsVM.TweakEntry
    @StateObject private var prefs = TweakPrefStore()

    var body: some View {
        List {
            ForEach(Array(entry.specifiers.enumerated()), id: \.offset) { idx, spec in
                specifierView(spec, index: idx)
            }

            if entry.specifiers.isEmpty {
                // Fallback: show raw key-value preferences
                Section("Stored Preferences") {
                    ForEach(prefs.keys.sorted(), id: \.self) { key in
                        prefRow(key: key)
                    }
                    if prefs.keys.isEmpty {
                        Text("No preferences saved yet")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .navigationTitle(entry.label)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { prefs.load(identifier: entry.identifier) }
    }

    // MARK: - Specifier Renderers

    @ViewBuilder
    private func specifierView(_ spec: [String: Any], index: Int) -> some View {
        let cellType = spec["cell"] as? String ?? ""
        let label = spec["label"] as? String ?? ""
        let key = spec["key"] as? String
        let defaults = spec["defaults"] as? String ?? entry.identifier

        switch cellType {
        case "PSGroupCell":
            if !label.isEmpty {
                Section(label) { EmptyView() }
            }

        case "PSToggleSwitchCell":
            if let key {
                let defaultVal = spec["default"] as? Bool ?? false
                Toggle(label, isOn: Binding(
                    get: { prefs.bool(key, default: defaultVal) },
                    set: {
                        prefs.set(key, value: $0)
                        prefs.save(identifier: defaults)
                        notifyPreferenceChange(defaults)
                    }
                ))
            }

        case "PSSliderCell":
            if let key {
                let min = spec["min"] as? Double ?? 0
                let max = spec["max"] as? Double ?? 1
                let defaultVal = spec["default"] as? Double ?? min
                VStack(alignment: .leading, spacing: 4) {
                    if !label.isEmpty {
                        HStack {
                            Text(label)
                            Spacer()
                            Text(String(format: "%.1f", prefs.double(key, default: defaultVal)))
                                .foregroundColor(.secondary)
                                .monospacedDigit()
                        }
                    }
                    Slider(
                        value: Binding(
                            get: { prefs.double(key, default: defaultVal) },
                            set: {
                                prefs.set(key, value: $0)
                                prefs.save(identifier: defaults)
                                notifyPreferenceChange(defaults)
                            }
                        ),
                        in: min...max
                    )
                }
            }

        case "PSEditTextCell", "PSSecureEditTextCell":
            if let key {
                let defaultVal = spec["default"] as? String ?? ""
                HStack {
                    Text(label)
                    Spacer()
                    TextField("", text: Binding(
                        get: { prefs.string(key, default: defaultVal) },
                        set: {
                            prefs.set(key, value: $0)
                            prefs.save(identifier: defaults)
                        }
                    ))
                    .multilineTextAlignment(.trailing)
                    .foregroundColor(.secondary)
                }
            }

        case "PSSegmentCell", "PSListItemCell":
            if let key, let values = spec["validValues"] as? [Any],
               let titles = spec["validTitles"] as? [String] {
                let defaultVal = spec["default"] as? String ?? ""
                Picker(label, selection: Binding(
                    get: { prefs.string(key, default: defaultVal) },
                    set: {
                        prefs.set(key, value: $0)
                        prefs.save(identifier: defaults)
                        notifyPreferenceChange(defaults)
                    }
                )) {
                    ForEach(Array(zip(values, titles)), id: \.1) { val, title in
                        Text(title).tag("\(val)")
                    }
                }
            }

        case "PSStaticTextCell":
            if !label.isEmpty {
                Text(label)
                    .foregroundColor(.secondary)
            }

        case "PSButtonCell":
            if !label.isEmpty {
                Button(label) {
                    // Button actions from preference bundles require
                    // loading the bundle's principal class
                }
                .tint(.cyan)
            }

        case "PSTitleValueCell":
            if let key {
                LabeledContent(label) {
                    Text(prefs.string(key, default: spec["default"] as? String ?? ""))
                        .foregroundColor(.secondary)
                }
            }

        case "PSLinkCell", "PSLinkListCell":
            // Sub-page link — show as navigation item
            if !label.isEmpty {
                NavigationLink(label) {
                    Text("Sub-page: \(label)")
                        .foregroundColor(.secondary)
                }
            }

        case "PSColorCell":
            if let key {
                let defaultVal = spec["default"] as? String ?? "#007AFF"
                ColorPicker(label, selection: Binding(
                    get: { Color(tweakHex: prefs.string(key, default: defaultVal)) },
                    set: {
                        prefs.set(key, value: $0.tweakHex)
                        prefs.save(identifier: defaults)
                        notifyPreferenceChange(defaults)
                    }
                ))
            }

        default:
            if !label.isEmpty {
                Text(label)
                    .foregroundColor(.primary)
            }
        }
    }

    @ViewBuilder
    private func prefRow(key: String) -> some View {
        let value = prefs.values[key]
        HStack {
            Text(key)
                .font(.subheadline.weight(.medium))
            Spacer()
            if let boolVal = value as? Bool {
                Toggle("", isOn: Binding(
                    get: { boolVal },
                    set: {
                        prefs.set(key, value: $0)
                        prefs.save(identifier: entry.identifier)
                        notifyPreferenceChange(entry.identifier)
                    }
                ))
                .labelsHidden()
            } else {
                Text("\(value ?? "nil")")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
    }

    private func notifyPreferenceChange(_ identifier: String) {
        let name = CFNotificationName(rawValue: identifier as CFString)
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            name, nil, nil, true
        )
    }
}

// MARK: - Preference Store

@MainActor
final class TweakPrefStore: ObservableObject {
    @Published var values: [String: Any] = [:]
    var keys: [String] { Array(values.keys) }

    func load(identifier: String) {
        let path = "/var/mobile/Library/Preferences/\(identifier).plist"
        if let dict = NSDictionary(contentsOfFile: path) as? [String: Any] {
            values = dict
        } else {
            // Try reading from UserDefaults domain
            if let dict = UserDefaults.standard.persistentDomain(forName: identifier) {
                values = dict
            }
        }
    }

    func save(identifier: String) {
        let path = "/var/mobile/Library/Preferences/\(identifier).plist"
        (values as NSDictionary).write(toFile: path, atomically: true)
    }

    func bool(_ key: String, default fallback: Bool) -> Bool {
        values[key] as? Bool ?? fallback
    }

    func double(_ key: String, default fallback: Double) -> Double {
        (values[key] as? NSNumber)?.doubleValue ?? fallback
    }

    func string(_ key: String, default fallback: String) -> String {
        values[key] as? String ?? fallback
    }

    func set(_ key: String, value: Any) {
        values[key] = value
    }
}

// MARK: - Color Extension

private extension Color {
    init(tweakHex hex: String) {
        let h = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var rgb: UInt64 = 0
        Scanner(string: h).scanHexInt64(&rgb)
        self.init(
            red: Double((rgb >> 16) & 0xFF) / 255,
            green: Double((rgb >> 8) & 0xFF) / 255,
            blue: Double(rgb & 0xFF) / 255
        )
    }

    var tweakHex: String {
        let uic = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uic.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
    }
}
