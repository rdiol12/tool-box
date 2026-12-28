import SwiftUI

/// Wraps the original Zebra UIKit app in a SwiftUI view via UIViewControllerRepresentable.
struct ZebraLauncherView: UIViewControllerRepresentable {

    func makeUIViewController(context: Context) -> UINavigationController {
        // Instantiate Zebra's main tab bar controller
        let zebraVC = ZBTabBarController()
        let nav = UINavigationController(rootViewController: zebraVC)
        nav.navigationBar.prefersLargeTitles = true
        return nav
    }

    func updateUIViewController(_ uiViewController: UINavigationController, context: Context) {
        // No updates needed
    }
}

/// SwiftUI wrapper that launches Zebra in a full-screen sheet
struct ZebraPackageManagerView: View {
    @State private var showZebra = false

    var body: some View {
        VStack(spacing: 20) {
            // Header
            VStack(spacing: 12) {
                Image(systemName: "shippingbox.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(.linearGradient(
                        colors: [.cyan, .blue],
                        startPoint: .top,
                        endPoint: .bottom
                    ))

                Text("Zebra")
                    .font(.title.weight(.bold))
                Text("Package Manager for iOS")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding(.top, 40)

            Spacer()

            // Status checks
            VStack(alignment: .leading, spacing: 12) {
                StatusCheck(label: "Kernel R/W", ready: ExploitManager.shared.isReady)
                StatusCheck(label: "Sandbox Escape", ready: SandboxEscape.shared.sandboxEscaped)
                StatusCheck(label: "VFS Ready", ready: SandboxEscape.shared.vfsReady)
                StatusCheck(label: "dpkg available", ready: checkDpkg())
            }
            .padding()
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal)

            Spacer()

            // Launch button
            Button(action: { showZebra = true }) {
                HStack {
                    Image(systemName: "shippingbox")
                    Text("Open Zebra")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(GlowButtonStyle(color: .cyan))
            .padding(.horizontal, 32)
            .disabled(!ExploitManager.shared.isReady)

            // Info
            VStack(spacing: 4) {
                Text("Zebra by Wilson Styres & contributors")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                Text("GPL-3.0 License")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .padding(.bottom, 20)
        }
        .fullScreenCover(isPresented: $showZebra) {
            ZebraFullScreen()
        }
        .navigationTitle("Zebra")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func checkDpkg() -> Bool {
        FileManager.default.fileExists(atPath: "/usr/bin/dpkg") ||
        FileManager.default.fileExists(atPath: "/var/jb/usr/bin/dpkg")
    }
}

struct StatusCheck: View {
    let label: String
    let ready: Bool

    var body: some View {
        HStack {
            Image(systemName: ready ? "checkmark.circle.fill" : "xmark.circle")
                .foregroundColor(ready ? .green : .red)
            Text(label)
                .font(.subheadline)
            Spacer()
            Text(ready ? "Ready" : "Not Ready")
                .font(.caption)
                .foregroundColor(ready ? .green : .secondary)
        }
    }
}

/// Full-screen Zebra with dismiss button
struct ZebraFullScreen: View {
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ZebraLauncherView()
                .ignoresSafeArea()

            Button(action: { dismiss() }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .padding()
        }
    }
}
