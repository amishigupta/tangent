import SwiftUI

/// The Ideas tab: every idea with its mode and how many memos it has.
struct IdeasView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        NavigationStack {
            List(appState.ideas) { idea in
                NavigationLink(value: idea.id) {
                    row(for: idea)
                }
            }
            .navigationTitle("Ideas")
            .navigationDestination(for: UUID.self) { ideaID in
                IdeaDetailView(ideaID: ideaID)
            }
        }
    }

    private func row(for idea: Idea) -> some View {
        let count = appState.memos(for: idea).count
        return VStack(alignment: .leading, spacing: 6) {
            Text(idea.title)
                .font(.headline)
            Text(idea.summary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            HStack(spacing: 12) {
                Label(idea.mode.label, systemImage: idea.mode.systemImage)
                Label("\(count) \(count == 1 ? "memo" : "memos")", systemImage: "waveform")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    IdeasView()
        .environment(AppState())
}
