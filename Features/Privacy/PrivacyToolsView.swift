import SwiftUI

struct PrivacyToolsView: View {
    var body: some View {
        List {
            Section("App Privacy") {
                FeatureRow(icon: "lock.app.dpad", title: "App Lock",
                           subtitle: "Lock apps with Face ID / passcode",
                           destination: AnyView(AppLockView()))
                FeatureRow(icon: "eye.slash", title: "Stealth Apps",
                           subtitle: "Hide apps from home & search",
                           destination: AnyView(StealthAppsView()))
                FeatureRow(icon: "photo.on.rectangle.angled", title: "Photo Vault",
                           subtitle: "Hidden encrypted photo storage",
                           destination: AnyView(PlaceholderView(title: "Photo Vault")))
            }

            Section("Permissions") {
                FeatureRow(icon: "camera.metering.spot", title: "Sensor Firewall",
                           subtitle: "Block camera/mic/GPS per-app",
                           destination: AnyView(SensorFirewallView()))
                FeatureRow(icon: "pip.fill", title: "Force PiP",
                           subtitle: "Picture-in-Picture for any app",
                           destination: AnyView(ForcePipView()))
            }

            Section("Network Privacy") {
                FeatureRow(icon: "network.badge.shield.half.filled", title: "Per-App VPN",
                           subtitle: "Route specific apps through VPN",
                           destination: AnyView(PlaceholderView(title: "Per-App VPN")))
                FeatureRow(icon: "location.slash", title: "Location Spoof",
                           subtitle: "Override GPS coordinates",
                           destination: AnyView(LocationSpoofView()))
            }
        }
        .navigationTitle("Privacy")
    }
}

// MARK: – App Lock

struct AppLockView: View {
    @State private var lockedApps: Set<String> = []
    @State private var apps: [(String, String)] = [] // (bundleID, name)

    var body: some View {
        List {
            ForEach(apps, id: \.0) { bundle, name in
                HStack {
                    Text(name)
                        .font(.subheadline)
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { lockedApps.contains(bundle) },
                        set: { on in
                            if on { lockedApps.insert(bundle) }
                            else { lockedApps.remove(bundle) }
                        }
                    ))
                    .tint(.cyan)
                }
            }
        }
        .navigationTitle("App Lock")
        .onAppear { loadApps() }
    }

    private func loadApps() {
        // List installed apps
        apps = [
            ("com.apple.mobilesafari", "Safari"),
            ("com.apple.mobilemail", "Mail"),
            ("com.apple.Preferences", "Settings"),
            ("com.apple.mobilenotes", "Notes"),
            ("com.apple.Photos", "Photos"),
        ]
    }
}

// MARK: – Stealth Apps

struct StealthAppsView: View {
    @State private var hiddenApps: Set<String> = []

    let systemApps = [
        ("com.apple.calculator", "Calculator"),
        ("com.apple.compass", "Compass"),
        ("com.apple.measure", "Measure"),
        ("com.apple.tips", "Tips"),
        ("com.apple.stocks", "Stocks"),
        ("com.apple.news", "News"),
    ]

    var body: some View {
        Form {
            Section("Hide from Home Screen & Spotlight") {
                ForEach(systemApps, id: \.0) { bundle, name in
                    HStack {
                        Text(name)
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { hiddenApps.contains(bundle) },
                            set: { on in
                                if on { hiddenApps.insert(bundle) }
                                else { hiddenApps.remove(bundle) }
                            }
                        ))
                        .tint(.orange)
                    }
                }
            }

            Section {
                Button("Apply & Respring") { }
                    .frame(maxWidth: .infinity)
                    .tint(.cyan)
            }
        }
        .navigationTitle("Stealth Apps")
    }
}

// MARK: – Sensor Firewall

struct SensorFirewallView: View {
    @State private var cameraBlocked: Set<String> = []
    @State private var micBlocked: Set<String> = []
    @State private var locationBlocked: Set<String> = []

    var body: some View {
        Form {
            Section("Camera Access") {
                Text("Block camera per-app beyond system settings")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Microphone Access") {
                Text("Block microphone per-app")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Location Access") {
                Text("Block location per-app")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .navigationTitle("Sensor Firewall")
    }
}

// MARK: – Force PiP

struct ForcePipView: View {
    @State private var enabled = false

    var body: some View {
        Form {
            Section {
                Toggle("Force PiP for All Apps", isOn: $enabled)
                    .tint(.cyan)
                Text("Enables Picture-in-Picture even when apps disable it.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section {
                Button("Apply") {
                    // Modify AVPictureInPictureController behavior via SpringBoard
                }
                .frame(maxWidth: .infinity)
                .tint(.cyan)
            }
        }
        .navigationTitle("Force PiP")
    }
}

// MARK: – Location Spoof

struct LocationSpoofView: View {
    @State private var latitude = ""
    @State private var longitude = ""
    @State private var active = false

    let presets = [
        ("Tokyo", "35.6762", "139.6503"),
        ("New York", "40.7128", "-74.0060"),
        ("London", "51.5074", "-0.1278"),
        ("Jerusalem", "31.7683", "35.2137"),
        ("Sydney", "-33.8688", "151.2093"),
    ]

    var body: some View {
        Form {
            Section("Coordinates") {
                HStack {
                    TextField("Latitude", text: $latitude)
                        .keyboardType(.decimalPad)
                    TextField("Longitude", text: $longitude)
                        .keyboardType(.decimalPad)
                }
            }

            Section("Presets") {
                ForEach(presets, id: \.0) { name, lat, lng in
                    Button(action: { latitude = lat; longitude = lng }) {
                        HStack {
                            Text(name)
                            Spacer()
                            Text("\(lat), \(lng)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }

            Section {
                Toggle("Active", isOn: $active)
                    .tint(.green)
            }

            Section {
                Button(active ? "Update Location" : "Start Spoofing") {
                    // Patch CoreLocation in-process
                }
                .frame(maxWidth: .infinity)
                .tint(.cyan)
            }
        }
        .navigationTitle("Location Spoof")
    }
}
