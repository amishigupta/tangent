import SwiftUI
import SwiftData

/// The app's main screen: a tab bar with Recordings and Ideas.
struct ContentView: View {
    @State private var appState = AppState()

    var body: some View {
        TabView(selection: $appState.selectedTab) {
            Tab("Recordings", systemImage: "waveform", value: AppState.Tab.recordings) {
                RecordingsView()
            }
            Tab("Ideas", systemImage: "lightbulb", value: AppState.Tab.ideas) {
                IdeasView()
            }
        }
        .environment(appState)   // lets every screen inside reach the shared AppState
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Recording.self, inMemory: true)
}
