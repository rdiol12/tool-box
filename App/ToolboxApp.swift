import SwiftUI

@main
struct ToolboxApp: App {
    @StateObject private var exploitManager = ExploitManager.shared
    @StateObject private var themeManager = ThemeManager.shared
    @StateObject private var tweakPersistence = TweakPersistence.shared

    var body: some Scene {
        WindowGroup {
            if exploitManager.isReady {
                MainTabView()
                    .environmentObject(exploitManager)
                    .environmentObject(themeManager)
                    .preferredColorScheme(.dark)
                    .onAppear { restoreTweaks() }
            } else {
                ExploitLaunchView()
                    .environmentObject(exploitManager)
                    .preferredColorScheme(.dark)
            }
        }
    }

    private func restoreTweaks() {
        guard tweakPersistence.restoredCount == 0 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            tweakPersistence.restoreAfterExploit()
            RespringMonitor.shared.start()
        }
    }
}
