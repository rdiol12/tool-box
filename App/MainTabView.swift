import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tabItem {
                    Image(systemName: "square.grid.2x2")
                    Text("Dashboard")
                }
                .tag(0)

            TweaksHubView()
                .tabItem {
                    Image(systemName: "paintbrush")
                    Text("Tweaks")
                }
                .tag(1)

            ToolsHubView()
                .tabItem {
                    Image(systemName: "wrench.and.screwdriver")
                    Text("Tools")
                }
                .tag(2)

            FileManagerView()
                .tabItem {
                    Image(systemName: "folder")
                    Text("Files")
                }
                .tag(3)

            TweakSettingsView()
                .tabItem {
                    Image(systemName: "puzzlepiece.extension")
                    Text("Tweak Settings")
                }
                .tag(4)

            SettingsView()
                .tabItem {
                    Image(systemName: "gearshape")
                    Text("Settings")
                }
                .tag(5)
        }
        .tint(.cyan)
    }
}
