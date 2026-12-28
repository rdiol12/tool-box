import SwiftUI

struct SpringBoardCustomizerView: View {
    @State private var dockBlur = true
    @State private var folderBlur = true
    @State private var iconSize: Double = 60
    @State private var dockIconCount: Double = 4
    @State private var homeRows: Double = 6
    @State private var homeCols: Double = 4
    @State private var hideLabels = false
    @State private var hideDock = false
    @State private var hideBadges = false
    @State private var hidePageDots = false

    var body: some View {
        Form {
            Section("Dock") {
                Toggle("Dock Background Blur", isOn: $dockBlur)
                Toggle("Hide Dock", isOn: $hideDock)
                HStack {
                    Text("Dock Icons")
                    Spacer()
                    Text("\(Int(dockIconCount))")
                        .foregroundColor(.secondary)
                }
                Slider(value: $dockIconCount, in: 3...6, step: 1)
            }

            Section("Icons") {
                HStack {
                    Text("Icon Size")
                    Spacer()
                    Text("\(Int(iconSize))pt")
                        .foregroundColor(.secondary)
                }
                Slider(value: $iconSize, in: 40...80, step: 2)

                Toggle("Hide Icon Labels", isOn: $hideLabels)
                Toggle("Hide Badges", isOn: $hideBadges)
            }

            Section("Layout") {
                HStack {
                    Text("Rows")
                    Spacer()
                    Text("\(Int(homeRows))")
                        .foregroundColor(.secondary)
                }
                Slider(value: $homeRows, in: 3...10, step: 1)

                HStack {
                    Text("Columns")
                    Spacer()
                    Text("\(Int(homeCols))")
                        .foregroundColor(.secondary)
                }
                Slider(value: $homeCols, in: 3...6, step: 1)

                Toggle("Hide Page Dots", isOn: $hidePageDots)
            }

            Section("Folders") {
                Toggle("Folder Background Blur", isOn: $folderBlur)
            }

            Section {
                Button(action: applyChanges) {
                    HStack {
                        Spacer()
                        Label("Apply & Respring", systemImage: "arrow.triangle.2.circlepath")
                            .fontWeight(.semibold)
                        Spacer()
                    }
                }
                .tint(.cyan)
            }
        }
        .navigationTitle("SpringBoard")
    }

    private func applyChanges() {
        // Write MobileGestalt / SpringBoard plist overrides via VFS
        let sbPrefs = "/var/mobile/Library/Preferences/com.apple.springboard.plist"
        // TODO: apply values via plist modification + respring
    }
}
