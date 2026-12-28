import SwiftUI

/// Tweaks tab — all visual/behavior customizations from lara + new ones.
struct TweaksHubView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("Appearance") {
                    FeatureRow(icon: "apps.iphone", title: "SpringBoard", subtitle: "Home screen, dock, icons",
                               destination: AnyView(SpringBoardCustomizerView()))
                    FeatureRow(icon: "wifi", title: "Status Bar", subtitle: "Clock, carrier, icons",
                               destination: AnyView(StatusBarEditorView()))
                    FeatureRow(icon: "textformat", title: "Font Overwrite", subtitle: "System-wide custom font",
                               destination: AnyView(FontOverwriteView()))
                    FeatureRow(icon: "paintpalette", title: "System Colors", subtitle: "Accent & tint colors",
                               destination: AnyView(SystemColorView()))
                    FeatureRow(icon: "sparkles", title: "Animation Speed", subtitle: "Faster/slower transitions",
                               destination: AnyView(AnimationSpeedView()))
                }

                Section("Lock Screen") {
                    FeatureRow(icon: "key", title: "Passcode Themes", subtitle: "Custom passcode UI",
                               destination: AnyView(PasscodeThemesView()))
                    FeatureRow(icon: "lock", title: "Lock Screen Shortcuts", subtitle: "Replace bottom buttons",
                               destination: AnyView(PlaceholderView(title: "Lock Shortcuts")))
                    FeatureRow(icon: "battery.100.bolt", title: "Charge Animation", subtitle: "Custom charge screen",
                               destination: AnyView(PlaceholderView(title: "Charge")))
                }

                Section("Effects") {
                    FeatureRow(icon: "drop.fill", title: "Liquid Glass", subtitle: "Blur & glass tweaks",
                               destination: AnyView(PlaceholderView(title: "Liquid Glass")))
                    FeatureRow(icon: "circle.grid.3x3", title: "Cylinder", subtitle: "62 page-turn animations",
                               destination: AnyView(PlaceholderView(title: "Cylinder")))
                    FeatureRow(icon: "snowflake", title: "Snow", subtitle: "Snowfall overlay",
                               destination: AnyView(PlaceholderView(title: "Snow")))
                    FeatureRow(icon: "arrow.down.to.line", title: "Gravity", subtitle: "Physics on icons",
                               destination: AnyView(PlaceholderView(title: "Gravity")))
                    FeatureRow(icon: "arrow.up.and.down.and.sparkles", title: "Icon Bounce", subtitle: "Bouncing icons",
                               destination: AnyView(PlaceholderView(title: "IconBounce")))
                }

                Section("Overwrite") {
                    FeatureRow(icon: "creditcard", title: "Card Overwrite", subtitle: "Custom Wallet cards",
                               destination: AnyView(PlaceholderView(title: "Card Overwrite")))
                    FeatureRow(icon: "doc.richtext", title: "Custom Overwrite", subtitle: "Overwrite system assets",
                               destination: AnyView(PlaceholderView(title: "Custom Overwrite")))
                }

                Section("Tweak Loader") {
                    FeatureRow(icon: "wand.and.stars", title: "Tweak Loader", subtitle: "Recipes, home layout, themes",
                               destination: AnyView(TweakLoaderView()))
                    FeatureRow(icon: "paintbrush.pointed", title: "SnowBoard Lite", subtitle: "Icon theming engine",
                               destination: AnyView(PlaceholderView(title: "SnowBoard")))
                }
            }
            .navigationTitle("Tweaks")
        }
    }
}
