import SwiftUI

enum ThemeColor: String, CaseIterable {
    case cyan, blue, purple, green, orange, red

    var color: Color {
        switch self {
        case .cyan: return .cyan
        case .blue: return .blue
        case .purple: return .purple
        case .green: return .green
        case .orange: return .orange
        case .red: return .red
        }
    }
}

final class ThemeManager: ObservableObject {
    static let shared = ThemeManager()

    @Published var accentColor: ThemeColor = .cyan {
        didSet { UserDefaults.standard.set(accentColor.rawValue, forKey: "theme.accent") }
    }

    init() {
        if let saved = UserDefaults.standard.string(forKey: "theme.accent"),
           let color = ThemeColor(rawValue: saved) {
            accentColor = color
        }
    }
}
