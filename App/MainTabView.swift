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

            JailbreakSettingsView()
                .tabItem {
                    Image(systemName: "lock.open")
                    Text("Jailbreak")
                }
                .tag(1)

            TweaksHubView()
                .tabItem {
                    Image(systemName: "paintbrush")
                    Text("Tweaks")
                }
                .tag(2)

            ToolsHubView()
                .tabItem {
                    Image(systemName: "wrench.and.screwdriver")
                    Text("Tools")
                }
                .tag(3)

            FileManagerView()
                .tabItem {
                    Image(systemName: "folder")
                    Text("Files")
                }
                .tag(4)

            TweakSettingsView()
                .tabItem {
                    Image(systemName: "puzzlepiece.extension")
                    Text("Tweak Settings")
                }
                .tag(5)

            SettingsView()
                .tabItem {
                    Image(systemName: "gearshape")
                    Text("Settings")
                }
                .tag(6)
        }
        .tint(.cyan)
    }
}
