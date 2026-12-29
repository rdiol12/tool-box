import SwiftUI

/// Tools tab — system tools, network, NFC, admin, automation.
struct ToolsHubView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("System") {
                    FeatureRow(icon: "cpu", title: "System Info", subtitle: "Device, kernel, memory",
                               destination: AnyView(ToolboxSystemInfoView()))
                    FeatureRow(icon: "list.bullet.rectangle", title: "Processes", subtitle: "Running processes",
                               destination: AnyView(ProcessManagerView()))
                    FeatureRow(icon: "doc.text.magnifyingglass", title: "System Log", subtitle: "Live syslog stream",
                               destination: AnyView(SystemLogView()))
                    FeatureRow(icon: "doc.text", title: "Plist Editor", subtitle: "Browse & edit plists",
                               destination: AnyView(ToolboxPlistBrowserView()))
                    FeatureRow(icon: "gearshape.2", title: "MobileGestalt", subtitle: "Device feature flags",
                               destination: AnyView(MobileGestaltView()))
                }

                Section("Network") {
                    FeatureRow(icon: "magnifyingglass", title: "Port Scanner", subtitle: "Scan for open ports",
                               destination: AnyView(PortScannerView()))
                    FeatureRow(icon: "bonjour", title: "mDNS Browser", subtitle: "Discover LAN services",
                               destination: AnyView(MDNSBrowserView()))
                    FeatureRow(icon: "shield.checkered", title: "Hosts / Ad Block", subtitle: "System-wide ad blocking",
                               destination: AnyView(HostsEditorView()))
                    FeatureRow(icon: "globe", title: "DNS Override", subtitle: "Custom DNS servers",
                               destination: AnyView(DNSOverrideView()))
                    FeatureRow(icon: "wifi.exclamationmark", title: "Wi-Fi Passwords", subtitle: "View saved passwords",
                               destination: AnyView(WifiPasswordsView()))
                }

                Section("NFC") {
                    FeatureRow(icon: "sensor.tag.radiowaves.forward", title: "Tag Reader", subtitle: "Read any NFC tag",
                               destination: AnyView(NFCReaderView()))
                    FeatureRow(icon: "pencil", title: "Tag Writer", subtitle: "Write NDEF records",
                               destination: AnyView(NFCWriterView()))
                    FeatureRow(icon: "doc.on.doc", title: "Tag Cloner", subtitle: "Dump & restore tags",
                               destination: AnyView(NFCClonerView()))
                    FeatureRow(icon: "wifi", title: "Wi-Fi NFC Tags", subtitle: "Provision Wi-Fi via NFC",
                               destination: AnyView(NFCWifiProvisionView()))
                    FeatureRow(icon: "barcode.viewfinder", title: "Asset Tags", subtitle: "IT inventory stickers",
                               destination: AnyView(NFCAssetTagView()))
                }

                Section("Privacy") {
                    FeatureRow(icon: "lock.app.dpad", title: "App Lock", subtitle: "Face ID lock per-app",
                               destination: AnyView(AppLockView()))
                    FeatureRow(icon: "eye.slash", title: "Stealth Apps", subtitle: "Hide apps",
                               destination: AnyView(StealthAppsView()))
                    FeatureRow(icon: "pip.fill", title: "Force PiP", subtitle: "PiP for all apps",
                               destination: AnyView(ForcePipView()))
                    FeatureRow(icon: "location.slash", title: "Location Spoof", subtitle: "Fake GPS",
                               destination: AnyView(LocationSpoofView()))
                }

                Section("Apps") {
                    FeatureRow(icon: "app.badge.checkmark", title: "App Manager", subtitle: "Browse app data",
                               destination: AnyView(AppManagerView()))
                    FeatureRow(icon: "bolt.circle", title: "JIT Enabler", subtitle: "Enable JIT compilation",
                               destination: AnyView(PlaceholderView(title: "JIT")))
                    FeatureRow(icon: "eye", title: "Hidden Icons", subtitle: "Show hidden system apps",
                               destination: AnyView(PlaceholderView(title: "Hidden Icons")))
                    FeatureRow(icon: "xmark.shield", title: "3 App Bypass", subtitle: "Sideload limit bypass",
                               destination: AnyView(PlaceholderView(title: "3 App Bypass")))
                    FeatureRow(icon: "lock.open", title: "App Decrypt", subtitle: "Decrypt app binaries",
                               destination: AnyView(PlaceholderView(title: "App Decrypt")))
                }

                Section("Automation") {
                    FeatureRow(icon: "clock", title: "Scheduled Tasks", subtitle: "Time-based actions",
                               destination: AnyView(ScheduledTasksView()))
                    FeatureRow(icon: "wifi.router", title: "Auto Profiles", subtitle: "Settings by location/Wi-Fi",
                               destination: AnyView(AutoProfilesView()))
                    FeatureRow(icon: "speaker.wave.3", title: "Per-App Volume", subtitle: "Individual app volumes",
                               destination: AnyView(PerAppVolumeView()))
                    FeatureRow(icon: "rectangle.split.2x1", title: "Split Screen", subtitle: "iPad multitasking on iPhone",
                               destination: AnyView(SplitScreenView()))
                    FeatureRow(icon: "app.connected.to.app.below.fill", title: "Background Keep-Alive",
                               subtitle: "Prevent app killing", destination: AnyView(BackgroundKeepAliveView()))
                }

                Section("Package Manager & Tweaks") {
                    FeatureRow(icon: "shippingbox.fill", title: "Zebra", subtitle: "Full package manager (Cydia/Sileo repos)",
                               destination: AnyView(ZebraPackageManagerView()))
                    FeatureRow(icon: "syringe", title: "Tweak Injection", subtitle: "Inject dylibs, trust cache, manage tweaks",
                               destination: AnyView(TweakInjectionView()))
                    FeatureRow(icon: "clock.arrow.2.circlepath", title: "Tweak Daemon", subtitle: "Auto-inject tweaks into processes",
                               destination: AnyView(TweakDaemonView()))
                    FeatureRow(icon: "slider.horizontal.3", title: "Tweak Preferences", subtitle: "Configure tweak settings",
                               destination: AnyView(TweakPreferencesView()))
                }

                Section("Maintenance") {
                    FeatureRow(icon: "arrow.clockwise", title: "OTA Control", subtitle: "Block/unblock updates",
                               destination: AnyView(OTAControlView()))
                    FeatureRow(icon: "trash", title: "Cache Cleaner", subtitle: "Clear caches",
                               destination: AnyView(PlaceholderView(title: "Cache Cleaner")))
                }
            }
            .navigationTitle("Tools")
        }
    }
}
