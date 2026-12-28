import SwiftUI

struct AutomationView: View {
    var body: some View {
        List {
            Section("Schedules") {
                FeatureRow(icon: "clock", title: "Scheduled Tasks",
                           subtitle: "Run actions at specific times",
                           destination: AnyView(ScheduledTasksView()))
                FeatureRow(icon: "wifi.router", title: "Auto Profiles",
                           subtitle: "Settings by Wi-Fi / location",
                           destination: AnyView(AutoProfilesView()))
            }

            Section("Triggers") {
                FeatureRow(icon: "sensor.tag.radiowaves.forward", title: "NFC Triggers",
                           subtitle: "Tap tag → run action",
                           destination: AnyView(NFCTriggersView()))
                FeatureRow(icon: "battery.75percent", title: "Battery Triggers",
                           subtitle: "Actions at battery levels",
                           destination: AnyView(PlaceholderView(title: "Battery Triggers")))
            }

            Section("System") {
                FeatureRow(icon: "app.connected.to.app.below.fill", title: "Background Keep-Alive",
                           subtitle: "Prevent apps from being killed",
                           destination: AnyView(BackgroundKeepAliveView()))
                FeatureRow(icon: "speaker.wave.3", title: "Per-App Volume",
                           subtitle: "Different volume per app",
                           destination: AnyView(PerAppVolumeView()))
                FeatureRow(icon: "rectangle.split.2x1", title: "Split Screen",
                           subtitle: "iPad-style multitasking on iPhone",
                           destination: AnyView(SplitScreenView()))
            }

            Section("Input") {
                FeatureRow(icon: "keyboard", title: "Keyboard Height",
                           subtitle: "Resize the system keyboard",
                           destination: AnyView(PlaceholderView(title: "Keyboard Height")))
                FeatureRow(icon: "hand.tap", title: "Custom Haptics",
                           subtitle: "Vibration patterns per contact/app",
                           destination: AnyView(PlaceholderView(title: "Custom Haptics")))
            }
        }
        .navigationTitle("Automation")
    }
}

// MARK: – Scheduled Tasks

struct ScheduledTasksView: View {
    @State private var tasks: [ScheduledTask] = [
        ScheduledTask(name: "Toggle Wi-Fi", time: "08:00", action: "wifi_on", enabled: true),
        ScheduledTask(name: "Night Mode", time: "22:00", action: "dark_mode", enabled: true),
    ]

    var body: some View {
        List {
            ForEach($tasks) { $task in
                HStack {
                    VStack(alignment: .leading) {
                        Text(task.name)
                            .font(.subheadline.weight(.medium))
                        Text(task.time)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Toggle("", isOn: $task.enabled)
                        .tint(.cyan)
                }
            }
        }
        .navigationTitle("Scheduled Tasks")
        .toolbar {
            Button(action: {}) {
                Image(systemName: "plus")
            }
        }
    }
}

struct ScheduledTask: Identifiable {
    let id = UUID()
    var name: String
    var time: String
    var action: String
    var enabled: Bool
}

// MARK: – Auto Profiles

struct AutoProfilesView: View {
    var body: some View {
        Form {
            Section("How it works") {
                Text("Automatically change settings when you connect to a specific Wi-Fi network or arrive at a location.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Profiles") {
                NavigationLink(destination: PlaceholderView(title: "Home")) {
                    HStack {
                        Image(systemName: "house.fill")
                            .foregroundColor(.green)
                        VStack(alignment: .leading) {
                            Text("Home")
                            Text("Wi-Fi: MyHomeNetwork")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                NavigationLink(destination: PlaceholderView(title: "Work")) {
                    HStack {
                        Image(systemName: "building.2.fill")
                            .foregroundColor(.blue)
                        VStack(alignment: .leading) {
                            Text("Work")
                            Text("Wi-Fi: ORT-College")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }

            Section {
                Button("Add Profile") { }
                    .frame(maxWidth: .infinity)
                    .tint(.cyan)
            }
        }
        .navigationTitle("Auto Profiles")
    }
}

// MARK: – Background Keep-Alive

struct BackgroundKeepAliveView: View {
    @State private var keepAliveApps: Set<String> = []

    var body: some View {
        Form {
            Section {
                Text("Prevent iOS from killing these apps in the background. Uses kernel proc flags.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Select Apps") {
                ForEach(["Safari", "Music", "Telegram", "WhatsApp"], id: \.self) { app in
                    Toggle(app, isOn: Binding(
                        get: { keepAliveApps.contains(app) },
                        set: { on in
                            if on { keepAliveApps.insert(app) }
                            else { keepAliveApps.remove(app) }
                        }
                    ))
                    .tint(.cyan)
                }
            }
        }
        .navigationTitle("Background Keep-Alive")
    }
}

// MARK: – Per-App Volume

struct PerAppVolumeView: View {
    @State private var volumes: [String: Double] = [
        "Music": 0.8,
        "Safari": 0.5,
        "YouTube": 0.6,
    ]

    var body: some View {
        Form {
            ForEach(Array(volumes.keys.sorted()), id: \.self) { app in
                VStack {
                    HStack {
                        Text(app)
                        Spacer()
                        Text("\(Int((volumes[app] ?? 0.5) * 100))%")
                            .foregroundColor(.secondary)
                    }
                    Slider(value: Binding(
                        get: { volumes[app] ?? 0.5 },
                        set: { volumes[app] = $0 }
                    ), in: 0...1)
                    .tint(.cyan)
                }
            }
        }
        .navigationTitle("Per-App Volume")
    }
}

// MARK: – Split Screen

struct SplitScreenView: View {
    @State private var enabled = false

    var body: some View {
        Form {
            Section {
                Toggle("Enable Split Screen", isOn: $enabled)
                    .tint(.cyan)
                Text("Forces iPad-style Split View and Slide Over multitasking on iPhone. Modifies MobileGestalt device capabilities.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section {
                Button("Apply & Respring") { }
                    .frame(maxWidth: .infinity)
                    .tint(.cyan)
            }
        }
        .navigationTitle("Split Screen")
    }
}
