import SwiftUI

struct PlistBrowserView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.text")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("Plist Browser")
                .font(.title2.bold())
            Text("Browse and edit property list files")
                .foregroundColor(.secondary)
        }
        .navigationTitle("Plist Editor")
    }
}
