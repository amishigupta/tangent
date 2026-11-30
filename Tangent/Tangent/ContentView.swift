import SwiftUI
import SwiftData

/// The app's main screen. For now it's just Recordings;
/// Phase 2 turns this into a tab bar with Recordings and Ideas.
struct ContentView: View {
    var body: some View {
        RecordingsView()
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Recording.self, inMemory: true)
}
