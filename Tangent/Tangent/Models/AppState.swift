import Foundation
import Observation

/// Shared state that more than one screen needs.
/// "@Observable" means any screen that reads these values redraws when they change.
@Observable
final class AppState {
    enum Tab: Hashable {
        case recordings, ideas
    }

    // MARK: Tabs and "Record next"

    var selectedTab: Tab = .recordings

    /// The question shown above the record button after tapping a "Record next" prompt.
    var recordingPrompt: String?

    /// The idea that question belongs to, so the answer is filed under it.
    var recordingIdeaID: UUID?

    /// Changes each time someone asks to start recording from another screen.
    /// The Recordings screen watches it and starts the recorder.
    var recordRequestID: UUID?

    /// Called by the Thinking partner's "Record next" buttons.
    func startRecording(answering prompt: String, for ideaID: UUID) {
        recordingPrompt = prompt
        recordingIdeaID = ideaID
        selectedTab = .recordings
        recordRequestID = UUID()
    }

    // MARK: Ideas (fake data for now; Supabase from Phase 3)

    var ideas: [Idea] = SampleData.ideas
    var memos: [Memo] = SampleData.memos
    var insights: [Insight] = SampleData.insights

    /// An idea's memos, oldest first, so memo 1 is the first one recorded.
    func memos(for idea: Idea) -> [Memo] {
        memos.filter { $0.ideaID == idea.id }.sorted { $0.createdAt < $1.createdAt }
    }

    func insights(for idea: Idea) -> [Insight] {
        insights.filter { $0.ideaID == idea.id }
    }

    /// Changes an idea's mode. (In Phase 6 this will also rebuild the idea in the new format.)
    func setMode(_ mode: CreativeMode, for ideaID: UUID) {
        guard let index = ideas.firstIndex(where: { $0.id == ideaID }) else { return }
        ideas[index].mode = mode
    }
}
