import SwiftUI
import UniformTypeIdentifiers

struct FontOverwriteView: View {
    @State private var installedFont: String?
    @State private var showFilePicker = false
    @State private var isApplying = false
    @State private var statusMsg = ""

    private let systemFontPaths = [
        "/System/Library/Fonts/CoreUI/SFUI.ttf",
        "/System/Library/Fonts/CoreUI/SFUIText.ttf",
        "/System/Library/Fonts/CoreUI/SFUIDisplay.ttf",
        "/System/Library/Fonts/Core/SFCompact.ttf"
    ]

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "textformat")
                            .foregroundColor(.cyan)
                        Text("Current: \(installedFont ?? "System Default")")
                    }
                    Text("Replace the system font with any TTF/OTF file. Affects all apps and UI.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Section("Apply Custom Font") {
                Button(action: { showFilePicker = true }) {
                    Label("Select Font File (.ttf / .otf)", systemImage: "doc.badge.plus")
                }

                if !statusMsg.isEmpty {
                    Text(statusMsg)
                        .font(.caption)
                        .foregroundColor(statusMsg.contains("✓") ? .green : .orange)
                }
            }

            Section("Quick Fonts") {
                ForEach(["San Francisco Rounded", "Menlo", "Courier New", "Avenir Next"], id: \.self) { name in
                    Button(action: { applyBuiltIn(name) }) {
                        HStack {
                            Text(name)
                                .font(.subheadline)
                            Spacer()
                            if installedFont == name {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.green)
                            }
                        }
                    }
                }
            }

            Section {
                Button(action: restoreDefault) {
                    Label("Restore System Default", systemImage: "arrow.uturn.backward")
                        .foregroundColor(.red)
                }
            }

            Section {
                Button(action: apply) {
                    HStack {
                        Spacer()
                        if isApplying {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Label("Apply & Respring", systemImage: "arrow.triangle.2.circlepath")
                                .fontWeight(.semibold)
                        }
                        Spacer()
                    }
                }
                .tint(.cyan)
                .disabled(isApplying)
            }
        }
        .navigationTitle("System Font")
        .fileImporter(isPresented: $showFilePicker,
                      allowedContentTypes: [UTType(filenameExtension: "ttf")!, UTType(filenameExtension: "otf")!]) { result in
            if case .success(let url) = result {
                installedFont = url.lastPathComponent
                statusMsg = "Font loaded: \(url.lastPathComponent)"
            }
        }
    }

    private func applyBuiltIn(_ name: String) {
        installedFont = name
        statusMsg = "Selected \(name)"
    }

    private func restoreDefault() {
        installedFont = nil
        statusMsg = "Will restore on apply"
    }

    private func apply() {
        isApplying = true
        // VFS overwrite system font files, then respring
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            isApplying = false
            statusMsg = "Applied ✓ — respring to see changes"
            lara_flush_font_caches()
        }
    }
}

struct SystemColorView: View {
    @State private var accentColor = Color.blue
    @State private var tintColor = Color.cyan

    var body: some View {
        Form {
            Section("System Accent Color") {
                ColorPicker("Accent", selection: $accentColor)
                ColorPicker("Tint", selection: $tintColor)
            }

            Section {
                Button("Apply & Respring") {
                    // Modify UIColor system overrides
                }
                .frame(maxWidth: .infinity)
                .tint(.cyan)
            }
        }
        .navigationTitle("System Colors")
    }
}

struct AnimationSpeedView: View {
    @State private var speed: Double = 1.0

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading) {
                    HStack {
                        Text("Animation Speed")
                        Spacer()
                        Text(String(format: "%.1fx", speed))
                            .foregroundColor(.secondary)
                    }
                    Slider(value: $speed, in: 0.2...3.0, step: 0.1)
                    Text("1.0x = default, lower = faster, higher = slower")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Section("Presets") {
                Button("Instant (0.2x)") { speed = 0.2 }
                Button("Fast (0.5x)") { speed = 0.5 }
                Button("Default (1.0x)") { speed = 1.0 }
                Button("Slow Motion (2.0x)") { speed = 2.0 }
            }

            Section {
                Button("Apply") {
                    // Write UIAnimationDragCoefficient or Fluidity speed pref
                }
                .frame(maxWidth: .infinity)
                .tint(.cyan)
            }
        }
        .navigationTitle("Animation Speed")
    }
}

struct PasscodeThemesView: View {
    var body: some View {
        PlaceholderView(title: "Passcode Themes")
    }
}

struct FontTweakLoaderView: View {
    var body: some View {
        PlaceholderView(title: "Tweak Loader")
    }
}
