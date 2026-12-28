import SwiftUI

struct StatusBarEditorView: View {
    @State private var showSeconds = false
    @State private var showDate = false
    @State private var showBatteryPercent = true
    @State private var showWifiName = false
    @State private var customTimeFormat = "HH:mm"
    @State private var hideCellular = false
    @State private var hideWifi = false
    @State private var hideBattery = false

    var body: some View {
        Form {
            Section("Clock") {
                Toggle("Show Seconds", isOn: $showSeconds)
                Toggle("Show Date", isOn: $showDate)
                HStack {
                    Text("Format")
                    Spacer()
                    TextField("HH:mm", text: $customTimeFormat)
                        .multilineTextAlignment(.trailing)
                        .font(.system(.body, design: .monospaced))
                        .frame(width: 120)
                }
            }

            Section("Battery") {
                Toggle("Show Percentage", isOn: $showBatteryPercent)
                Toggle("Hide Battery Icon", isOn: $hideBattery)
            }

            Section("Connectivity") {
                Toggle("Show Wi-Fi Network Name", isOn: $showWifiName)
                Toggle("Hide Wi-Fi Icon", isOn: $hideWifi)
                Toggle("Hide Cellular Icon", isOn: $hideCellular)
            }

            Section {
                Button(action: apply) {
                    HStack {
                        Spacer()
                        Label("Apply", systemImage: "checkmark.circle")
                            .fontWeight(.semibold)
                        Spacer()
                    }
                }
                .tint(.cyan)
            }
        }
        .navigationTitle("Status Bar")
    }

    private func apply() {
        // Modify StatusBar overrides via MobileGestalt / SpringBoard prefs
    }
}

struct CarrierTextView: View {
    @State private var carrierText = ""
    @State private var applied = false

    var body: some View {
        Form {
            Section("Custom Carrier Name") {
                TextField("Enter carrier text", text: $carrierText)
                Text("Leave empty to restore default")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section {
                Button(action: apply) {
                    HStack {
                        Spacer()
                        Label(applied ? "Applied ✓" : "Apply", systemImage: "checkmark.circle")
                            .fontWeight(.semibold)
                        Spacer()
                    }
                }
                .tint(applied ? .green : .cyan)
            }
        }
        .navigationTitle("Carrier Text")
    }

    private func apply() {
        // Write to carrier bundle override via VFS
        applied = true
    }
}
