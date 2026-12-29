import SwiftUI

struct CustomizationView: View {
    var body: some View {
        List {
            // MARK: – SpringBoard
            Section {
                FeatureRow(icon: "apps.iphone", title: "SpringBoard Customizer",
                           subtitle: "Home screen layout, dock, icons",
                           destination: AnyView(SpringBoardCustomizerView()))
                FeatureRow(icon: "app.badge", title: "App Icon Labels",
                           subtitle: "Hide, change font, change color",
                           destination: AnyView(PlaceholderView(title: "Icon Labels")))
                FeatureRow(icon: "square.grid.3x3", title: "App Switcher",
                           subtitle: "Grid layout, card style",
                           destination: AnyView(PlaceholderView(title: "App Switcher")))
                FeatureRow(icon: "arrow.counterclockwise", title: "Respring Options",
                           subtitle: "Custom respring logo",
                           destination: AnyView(PlaceholderView(title: "Respring")))
            } header: { Text("SpringBoard") }

            // MARK: – Status Bar
            Section {
                FeatureRow(icon: "wifi", title: "Status Bar Editor",
                           subtitle: "Reorder items, add seconds to clock",
                           destination: AnyView(StatusBarEditorView()))
                FeatureRow(icon: "antenna.radiowaves.left.and.right", title: "Carrier Text",
                           subtitle: "Custom carrier name",
                           destination: AnyView(CarrierTextView()))
            } header: { Text("Status Bar") }

            // MARK: – Lock Screen
            Section {
                FeatureRow(icon: "lock", title: "Lock Screen Shortcuts",
                           subtitle: "Replace flashlight & camera buttons",
                           destination: AnyView(PlaceholderView(title: "Lock Screen Shortcuts")))
                FeatureRow(icon: "key", title: "Passcode Themes",
                           subtitle: "Import .passthm / .zip themes",
                           destination: AnyView(PasscodeThemesView()))
                FeatureRow(icon: "battery.100.bolt", title: "Charging Animation",
                           subtitle: "Custom charge screen",
                           destination: AnyView(PlaceholderView(title: "Charging")))
            } header: { Text("Lock Screen") }

            // MARK: – Fonts & Colors
            Section {
                FeatureRow(icon: "textformat", title: "System Font",
                           subtitle: "Replace with any TTF/OTF",
                           destination: AnyView(FontOverwriteView()))
                FeatureRow(icon: "paintpalette", title: "System Colors",
                           subtitle: "Accent, tint, background colors",
                           destination: AnyView(SystemColorView()))
                FeatureRow(icon: "circle.lefthalf.filled", title: "Dark Mode Override",
                           subtitle: "Force dark mode on all apps",
                           destination: AnyView(PlaceholderView(title: "Dark Mode")))
            } header: { Text("Fonts & Colors") }

            // MARK: – Visual Effects
            Section {
                FeatureRow(icon: "drop.fill", title: "Liquid Glass",
                           subtitle: "Glass effects and blur tweaks",
                           destination: AnyView(PlaceholderView(title: "Liquid Glass")))
                FeatureRow(icon: "sparkles", title: "Animation Speed",
                           subtitle: "Faster/slower system animations",
                           destination: AnyView(AnimationSpeedView()))
                FeatureRow(icon: "rectangle.roundedtop", title: "Corner Radius",
                           subtitle: "Adjust screen corner rounding",
                           destination: AnyView(PlaceholderView(title: "Corner Radius")))
                FeatureRow(icon: "arrow.up.left.and.arrow.down.right", title: "Resolution",
                           subtitle: "Display scale factor",
                           destination: AnyView(PlaceholderView(title: "Resolution")))
            } header: { Text("Visual Effects") }

            // MARK: – Tweaks
            Section {
                FeatureRow(icon: "circle.grid.3x3", title: "Cylinder Effects",
                           subtitle: "62 page-turn animations",
                           destination: AnyView(PlaceholderView(title: "Cylinder")))
                FeatureRow(icon: "snowflake", title: "Snow Effect",
                           subtitle: "Snowfall overlay on SpringBoard",
                           destination: AnyView(PlaceholderView(title: "Snow")))
                FeatureRow(icon: "arrow.down.to.line", title: "Gravity",
                           subtitle: "Icons fall with gravity",
                           destination: AnyView(PlaceholderView(title: "Gravity")))
                FeatureRow(icon: "wand.and.stars", title: "Tweak Loader",
                           subtitle: "Recipes, themes, effects",
                           destination: AnyView(FontTweakLoaderView()))
            } header: { Text("Tweaks") }
        }
        .navigationTitle("Customize")
    }
}

// MARK: – Feature Row

struct FeatureRow<Destination: View>: View {
    let icon: String
    let title: String
    let subtitle: String
    let destination: Destination

    var body: some View {
        NavigationLink(destination: destination) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(.cyan)
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.medium))
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
    }
}

struct PlaceholderView: View {
    let title: String
    var body: some View {
        VStack {
            Image(systemName: "hammer")
                .font(.largeTitle)
                .foregroundColor(.secondary)
            Text("Coming Soon")
                .foregroundColor(.secondary)
        }
        .navigationTitle(title)
    }
}
