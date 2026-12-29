import SwiftUI

@main
struct ToolboxApp: App {
    @StateObject private var exploitManager = ExploitManager.shared
    @StateObject private var themeManager = ThemeManager.shared
    @StateObject private var tweakPersistence = TweakPersistence.shared
    @StateObject private var rebootPersistence = RebootPersistence.shared

    var body: some Scene {
        WindowGroup {
            if JailbreakManager.shared.isJailbroken {
                MainTabView()
                    .environmentObject(exploitManager)
                    .environmentObject(themeManager)
                    .preferredColorScheme(.dark)
            } else {
                ExploitLaunchView()
                    .environmentObject(exploitManager)
                    .preferredColorScheme(.dark)
                    .onAppear {
                        if rebootPersistence.shouldAutoRejailbreak() {
                            rebootPersistence.rejailbreak()
                        }
                    }
            }
        }
    }
}
