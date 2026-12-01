import SwiftUI
import SwiftData

/// The screen for one idea: Mind map, Notes, Draft and Timeline, a mode picker,
/// and a button that opens the Thinking partner sheet.
struct IdeaDetailView: View {
    let ideaID: UUID

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Query private var recordings: [Recording]

    /// Records more thoughts on this idea without leaving the mind map.
    @State private var recorder = AudioRecorder()

    enum Section: String, CaseIterable, Identifiable {
        case mindMap = "Mind map"
        case notes = "Notes"
        case draft = "Draft"
        case timeline = "Timeline"
        var id: String { rawValue }
    }

    @State private var section: Section = .mindMap
    @State private var showingPartner = false
    /// Set when a "Record next" prompt is tapped; acted on once the sheet has closed.
    @State private var promptToRecord: String?

    var body: some View {
        if let idea = appState.ideas.first(where: { $0.id == ideaID }) {
            content(for: idea)
        } else {
            ContentUnavailableView("Idea not found", systemImage: "lightbulb.slash")
        }
    }

    private func content(for idea: Idea) -> some View {
        VStack(spacing: 0) {
            // The segmented control: four joined buttons, one selected at a time.
            Picker("View", selection: $section) {
                ForEach(Section.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.bottom, 8)

            Group {
                switch section {
                case .mindMap: MindMapView(markdown: idea.mapMarkdown, links: idea.mapLinks)
                case .notes: NotesView(sections: idea.notes)
                case .draft: DraftView(markdown: idea.draft)
                case .timeline: MemoTimelineView(memos: appState.memos(for: idea))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationTitle(idea.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                modeMenu(for: idea)
            }
        }
        .safeAreaInset(edge: .bottom) {
            bottomBar(for: idea)
        }
        .sheet(isPresented: $showingPartner, onDismiss: recordChosenPrompt) {
            ThinkingPartnerView(
                insights: appState.insights(for: idea),
                prompts: unansweredPrompts(for: idea),
                onRecord: { prompt in
                    promptToRecord = prompt
                    showingPartner = false
                }
            )
        }
    }

    /// Thinking partner on the left, a record button on the right.
    /// While recording, a timer and level meter appear above them.
    private func bottomBar(for idea: Idea) -> some View {
        VStack(spacing: 8) {
            if recorder.permissionDenied {
                Text("Tangent needs the microphone. Turn it on in Settings.")
                    .font(.footnote)
            }
            if let message = recorder.errorMessage {
                Text(message).font(.footnote).foregroundStyle(.red)
            }
            if recorder.isRecording {
                HStack(spacing: 12) {
                    Text(recorder.elapsed.clockString)
                        .font(.headline.monospacedDigit())
                    LevelMeter(levels: recorder.levels)
                        .frame(height: 28)
                }
            }

            HStack(spacing: 16) {
                Button {
                    showingPartner = true
                } label: {
                    Label("Thinking partner", systemImage: "bubble.left.and.text.bubble.right")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .disabled(recorder.isRecording)

                RecordButton(isRecording: recorder.isRecording) {
                    if recorder.isRecording {
                        recorder.stop()
                    } else {
                        Task { await recorder.start() }
                    }
                }
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.bar)
        .onAppear {
            // Save each memo recorded here as belonging to this idea.
            recorder.onFinished = { id, fileName, duration in
                let recording = Recording(id: id, fileName: fileName, duration: duration,
                                          ideaID: idea.id, source: .ideaMap)
                modelContext.insert(recording)
                try? modelContext.save()
                Task { await MemoUploader.process(recording, context: modelContext) }
            }
        }
        .onDisappear {
            if recorder.isRecording { recorder.stop() }   // leaving the screen ends the recording
        }
    }

    /// The mode picker in the top-right corner.
    private func modeMenu(for idea: Idea) -> some View {
        Menu {
            Picker("Mode", selection: Binding(
                get: { idea.mode },
                set: { appState.setMode($0, for: idea.id) }
            )) {
                ForEach(CreativeMode.allCases) { mode in
                    Label(mode.label, systemImage: mode.systemImage).tag(mode)
                }
            }
        } label: {
            Label(idea.mode.label, systemImage: idea.mode.systemImage)
                .labelStyle(.titleAndIcon)
        }
    }

    /// The idea's "Record next" questions, minus any that already have a recorded answer.
    /// (From Phase 6, each new memo also brings a fresh set of questions from the AI.)
    private func unansweredPrompts(for idea: Idea) -> [String] {
        let answered = Set(recordings.filter { $0.ideaID == idea.id }.compactMap(\.prompt))
        return idea.nextPrompts.filter { !answered.contains($0) }
    }

    /// After the sheet closes, switch to Recordings and start recording.
    private func recordChosenPrompt() {
        guard let prompt = promptToRecord else { return }
        promptToRecord = nil
        appState.startRecording(answering: prompt, for: ideaID)
    }
}

#Preview {
    NavigationStack {
        IdeaDetailView(ideaID: SampleData.porchLightID)
    }
    .environment(AppState())
    .modelContainer(for: Recording.self, inMemory: true)
}
