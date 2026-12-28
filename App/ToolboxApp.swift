import SwiftUI

@main
struct ToolboxApp: App {
    @StateObject private var exploitManager = ExploitManager.shared
    @StateObject private var themeManager = ThemeManager.shared

    var body: some Scene {
        WindowGroup {
            if exploitManager.isReady {
                MainTabView()
                    .environmentObject(exploitManager)
                    .environmentObject(themeManager)
                    .preferredColorScheme(.dark)
            } else {
                ExploitLaunchView()
                    .environmentObject(exploitManager)
                    .preferredColorScheme(.dark)
            }
        }
    }
}
