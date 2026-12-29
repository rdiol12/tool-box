import SwiftUI

/// Wraps the original Zebra UIKit app in a SwiftUI view.
struct ZebraLauncherView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UINavigationController {
        // ZBTabBarController is an ObjC class from Zebra/
        let zebraClass: AnyClass? = NSClassFromString("ZBTabBarController")
        let vc: UIViewController
        if let cls = zebraClass as? UIViewController.Type {
            vc = cls.init()
        } else {
            vc = UIViewController()
            vc.view.backgroundColor = .systemBackground
            let label = UILabel()
            label.text = "Zebra not available"
            label.textColor = .secondaryLabel
            label.translatesAutoresizingMaskIntoConstraints = false
            vc.view.addSubview(label)
            NSLayoutConstraint.activate([
                label.centerXAnchor.constraint(equalTo: vc.view.centerXAnchor),
                label.centerYAnchor.constraint(equalTo: vc.view.centerYAnchor)
            ])
        }
        return UINavigationController(rootViewController: vc)
    }

    func updateUIViewController(_ uiViewController: UINavigationController, context: Context) {}
}

struct ZebraPackageManagerView: View {
    @State private var showZebra = false

    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 12) {
                Image(systemName: "shippingbox.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(.linearGradient(
                        colors: [.cyan, .blue],
                        startPoint: .top, endPoint: .bottom
                    ))
                Text("Zebra").font(.title.weight(.bold))
                Text("Package Manager for iOS").font(.subheadline).foregroundColor(.secondary)
            }
            .padding(.top, 40)
            Spacer()
            StatusCheck(label: "Kernel R/W", ready: ExploitManager.shared.isReady)
            StatusCheck(label: "Sandbox Escape", ready: SandboxEscape.shared.sandboxEscaped)
            Spacer()
            Button(action: { showZebra = true }) {
                HStack {
                    Image(systemName: "shippingbox")
                    Text("Open Zebra").fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(GlowButtonStyle(color: .cyan))
            .padding(.horizontal, 32)
            Text("Zebra by Wilson Styres · GPL-3.0").font(.caption2).foregroundColor(.secondary)
                .padding(.bottom, 20)
        }
        .fullScreenCover(isPresented: $showZebra) {
            ZStack(alignment: .topTrailing) {
                ZebraLauncherView().ignoresSafeArea()
                Button(action: { showZebra = false }) {
                    Image(systemName: "xmark.circle.fill").font(.title2).foregroundStyle(.secondary)
                }.padding()
            }
        }
        .navigationTitle("Zebra").navigationBarTitleDisplayMode(.inline)
    }
}

struct StatusCheck: View {
    let label: String; let ready: Bool
    var body: some View {
        HStack {
            Image(systemName: ready ? "checkmark.circle.fill" : "xmark.circle").foregroundColor(ready ? .green : .red)
            Text(label).font(.subheadline); Spacer()
            Text(ready ? "Ready" : "Not Ready").font(.caption).foregroundColor(ready ? .green : .secondary)
        }.padding(.horizontal, 32)
    }
}
