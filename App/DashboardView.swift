import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var exploit: ExploitManager

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Kernel status card
                    StatusCard()

                    // Quick actions grid
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 14) {
                        QuickAction(
                            icon: "shield.checkered",
                            title: "Sandbox",
                            subtitle: SandboxEscape.shared.sandboxEscaped ? "Escaped" : "Sandboxed",
                            color: SandboxEscape.shared.sandboxEscaped ? .green : .orange
                        ) {
                            _ = SandboxEscape.shared.initializeSystem()
                        }

                        QuickAction(
                            icon: "antenna.radiowaves.left.and.right",
                            title: "RemoteCall",
                            subtitle: "SpringBoard",
                            color: .purple
                        ) {
                            ds_remotecall_init()
                        }

                        QuickAction(
                            icon: "doc.on.doc",
                            title: "VFS",
                            subtitle: SandboxEscape.shared.vfsReady ? "Ready" : "Not init",
                            color: SandboxEscape.shared.vfsReady ? .green : .gray
                        ) {
                            _ = SandboxEscape.shared.initializeVFS()
                        }

                        QuickAction(
                            icon: "arrow.triangle.2.circlepath",
                            title: "Respring",
                            subtitle: "Restart SpringBoard",
                            color: .red
                        ) {
                            // kill SpringBoard via RemoteCall
                        }
                    }

                    // Feature categories
                    SectionHeader(title: "Categories")

                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 14) {
                        CategoryTile(icon: "paintbrush.fill", title: "Customize", color: .pink,
                                     destination: AnyView(CustomizationView()))
                        CategoryTile(icon: "lock.shield", title: "Privacy", color: .green,
                                     destination: AnyView(PrivacyToolsView()))
                        CategoryTile(icon: "network", title: "Network", color: .blue,
                                     destination: AnyView(NetworkToolsView()))
                        CategoryTile(icon: "sensor.tag.radiowaves.forward", title: "NFC", color: .orange,
                                     destination: AnyView(NFCToolsView()))
                        CategoryTile(icon: "terminal", title: "Admin", color: .cyan,
                                     destination: AnyView(AdminToolsView()))
                        CategoryTile(icon: "clock.arrow.circlepath", title: "Automate", color: .purple,
                                     destination: AnyView(AutomationView()))
                    }
                }
                .padding()
            }
            .background(Color(.systemBackground))
            .navigationTitle("Dashboard")
        }
    }
}

// MARK: – Status Card

struct StatusCard: View {
    @EnvironmentObject var exploit: ExploitManager

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Circle()
                    .fill(exploit.isReady ? Color.green : Color.red)
                    .frame(width: 10, height: 10)
                Text(exploit.isReady ? "Kernel R/W Active" : "Not Ready")
                    .font(.headline)
                    .foregroundColor(.primary)
                Spacer()
                Text("Load #\(exploit.loadCount)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Divider()

            HStack(spacing: 20) {
                StatItem(label: "Slide", value: String(format: "0x%llX", exploit.kernelSlide))
                StatItem(label: "Base", value: String(format: "0x%llX", exploit.kernelBase))
            }

            HStack(spacing: 20) {
                StatItem(label: "MTE", value: exploit.isMTEEnabled ? "Enabled" : "Off")
                StatItem(label: "Terminus", value: exploit.isTerminusReady ? "Ready" : "N/A")
                StatItem(label: "Carrier", value: exploit.carrierActive ? "Active" : "Down")
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.cyan.opacity(0.2), lineWidth: 1)
        )
    }
}

struct StatItem: View {
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
            Text(value)
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: – Quick Action

struct QuickAction: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.primary)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

// MARK: – Category Tile

struct CategoryTile<Destination: View>: View {
    let icon: String
    let title: String
    let color: Color
    let destination: Destination

    var body: some View {
        NavigationLink(destination: destination) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 80)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

// MARK: – Section Header

struct SectionHeader: View {
    let title: String
    var body: some View {
        HStack {
            Text(title)
                .font(.title3.weight(.bold))
            Spacer()
        }
    }
}
