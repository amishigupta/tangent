import SwiftUI
import SwiftData
import UIKit

/// The Recordings screen: a list of memos (newest first) and a big red record button.
struct RecordingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    @Query(sort: \Recording.createdAt, order: .reverse) private var recordings: [Recording]

    @State private var recorder = AudioRecorder()
    @State private var player = AudioPlayer()

    /// Which recordings to show. nil means All.
    @State private var filter: RecordingSource?

    /// The recordings that match the filter.
    private var shownRecordings: [Recording] {
        guard let filter else { return recordings }
        return recordings.filter { $0.source == filter }
    }

    var body: some View {
        NavigationStack {
            Group {
                if recordings.isEmpty {
                    ContentUnavailableView(
                        "No Recordings",
                        systemImage: "waveform",
                        description: Text("Tap the red button to capture an idea.")
                    )
                } else {
                    VStack(spacing: 0) {
                        filterPicker
                        if shownRecordings.isEmpty {
                            ContentUnavailableView(
                                "Nothing Here Yet",
                                systemImage: "line.3.horizontal.decrease.circle",
                                description: Text("No recordings match this filter.")
                            )
                        } else {
                            List {
                                ForEach(shownRecordings) { recording in
                                    row(for: recording)
                                }
                                .onDelete(perform: delete)
                            }
                            .listStyle(.plain)
                        }
                    }
                }
            }
            .navigationTitle("Recordings")
            .safeAreaInset(edge: .bottom) { recordPanel }
        }
        .onAppear {
            recorder.onFinished = save
            if appState.recordRequestID != nil { startRequestedRecording() }
        }
        // A "Record next" prompt was tapped in the Thinking partner sheet.
        .onChange(of: appState.recordRequestID) {
            startRequestedRecording()
        }
        // Once recording stops, the question has been answered, so hide it.
        .onChange(of: recorder.isRecording) { _, isRecording in
            if !isRecording { clearPrompt() }
        }
    }

    // MARK: - Filter

    /// All / Original / Questions / Idea map
    private var filterPicker: some View {
        Picker("Show", selection: $filter) {
            Text("All").tag(RecordingSource?.none)
            ForEach(RecordingSource.allCases) { source in
                Text(source.label).tag(Optional(source))
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal)
        .padding(.bottom, 8)
    }

    // MARK: - List row

    private func row(for recording: Recording) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            playButton(for: recording)
            uploadLabel(for: recording)
        }
        .padding(.vertical, 4)
    }

    private func playButton(for recording: Recording) -> some View {
        Button {
            player.toggle(recording)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(recording.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.headline)
                    sourceLabel(for: recording)
                    Text(recording.duration.clockString)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Spacer()
                Image(systemName: player.playingID == recording.id ? "stop.circle.fill" : "play.circle.fill")
                    .font(.title)
                    .foregroundStyle(.tint)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// The small status under each recording, and its transcript once it's ready.
    /// "Failed" and "Not transcribed" can be tapped to try again.
    @ViewBuilder
    private func uploadLabel(for recording: Recording) -> some View {
        // Show the words as soon as the phone has them, even if uploading is still to come.
        if let transcript = recording.transcript, !transcript.isEmpty {
            Text(transcript)
                .font(.subheadline)
        }

        switch recording.uploadStatus {
        case "uploading", "transcribing":
            HStack(spacing: 6) {
                ProgressView().controlSize(.mini)
                Text(recording.uploadStatus == "uploading" ? "Uploading…" : "Transcribing…")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        case "done":
            if recording.transcript?.isEmpty ?? true {
                Label("No speech heard", systemImage: "checkmark")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Label("Saved", systemImage: "checkmark.icloud")
                    .font(.caption)
                    .foregroundStyle(.green)
            }
        case "failed":
            retryButton(for: recording,
                        title: "Failed: \(recording.lastError ?? "Something went wrong.") Tap to retry.",
                        systemImage: "exclamationmark.icloud",
                        color: .red)
        case "uploaded":
            // Uploaded before transcription existed (Phase 3).
            retryButton(for: recording, title: "Not transcribed. Tap to transcribe",
                        systemImage: "text.bubble", color: .secondary)
        default:
            Label("Not uploaded", systemImage: "icloud.slash")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func retryButton(for recording: Recording, title: String, systemImage: String, color: Color) -> some View {
        Button {
            Task { await MemoUploader.process(recording, context: modelContext) }
        } label: {
            Label(title, systemImage: systemImage)
                .font(.caption)
                .foregroundStyle(color)
                .multilineTextAlignment(.leading)
        }
        .buttonStyle(.borderless)
    }

    /// Under the date: the question this memo answers, or the idea map it was recorded on.
    @ViewBuilder
    private func sourceLabel(for recording: Recording) -> some View {
        if let prompt = recording.prompt {
            Label(prompt, systemImage: "questionmark.bubble")
                .font(.footnote)
                .foregroundStyle(.tint)
        } else if recording.source == .ideaMap {
            Label("From the \(ideaTitle(recording.ideaID)) map", systemImage: "point.3.connected.trianglepath.dotted")
                .font(.footnote)
                .foregroundStyle(.tint)
        }
    }

    private func ideaTitle(_ id: UUID?) -> String {
        appState.ideas.first { $0.id == id }?.title ?? "idea"
    }

    // MARK: - Record panel (timer, level meter, red button)

    private var recordPanel: some View {
        VStack(spacing: 12) {
            if recorder.permissionDenied {
                VStack(spacing: 6) {
                    Text("Tangent needs the microphone to record. Turn it on in Settings.")
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                    .font(.footnote.bold())
                }
            }

            if let message = recorder.errorMessage {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }

            if let prompt = appState.recordingPrompt, recorder.isRecording {
                Text(prompt)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            if recorder.isRecording {
                Text(recorder.elapsed.clockString)
                    .font(.title2.monospacedDigit())
                LevelMeter(levels: recorder.levels)
                    .frame(height: 36)
            }

            RecordButton(isRecording: recorder.isRecording) {
                if recorder.isRecording {
                    recorder.stop()
                } else {
                    player.stop()
                    clearPrompt()   // a plain recording, not answering a question
                    Task { await recorder.start() }
                }
            }
        }
        .padding(.horizontal)
        .padding(.top, 16)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .background(.bar)
    }

    // MARK: - Recording from a prompt

    private func startRequestedRecording() {
        guard appState.recordRequestID != nil else { return }
        appState.recordRequestID = nil
        guard !recorder.isRecording else { return }   // already recording: just show the new question
        player.stop()
        Task { await recorder.start() }
    }

    // MARK: - Saving and deleting

    /// Saves a new recording. If it answered a Thinking partner question,
    /// it remembers the question and the idea it belongs to.
    private func save(id: UUID, fileName: String, duration: TimeInterval) {
        let recording: Recording
        if let prompt = appState.recordingPrompt {
            recording = Recording(id: id, fileName: fileName, duration: duration,
                                  ideaID: appState.recordingIdeaID, prompt: prompt, source: .question)
        } else {
            recording = Recording(id: id, fileName: fileName, duration: duration)
        }
        modelContext.insert(recording)
        try? modelContext.save()
        clearPrompt()
        Task { await MemoUploader.process(recording, context: modelContext) }
    }

    private func clearPrompt() {
        appState.recordingPrompt = nil
        appState.recordingIdeaID = nil
    }

    private func delete(at offsets: IndexSet) {
        let shown = shownRecordings
        for index in offsets {
            let recording = shown[index]
            if player.playingID == recording.id { player.stop() }
            try? FileManager.default.removeItem(at: recording.fileURL)  // the audio file
            modelContext.delete(recording)                               // the database record
        }
        try? modelContext.save()
    }
}

/// The big red button. A circle when idle, a rounded square while recording (like Voice Memos).
/// Also used on the idea screen.
struct RecordButton: View {
    let isRecording: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .stroke(Color.secondary.opacity(0.5), lineWidth: 4)
                    .frame(width: 76, height: 76)
                RoundedRectangle(cornerRadius: isRecording ? 8 : 32)
                    .fill(.red)
                    .frame(width: isRecording ? 32 : 64, height: isRecording ? 32 : 64)
            }
            .animation(.easeInOut(duration: 0.2), value: isRecording)
        }
        .accessibilityLabel(isRecording ? "Stop recording" : "Start recording")
    }
}

/// A row of bars showing recent loudness, newest on the right.
struct LevelMeter: View {
    let levels: [Float]

    var body: some View {
        HStack(alignment: .center, spacing: 3) {
            ForEach(Array(levels.enumerated()), id: \.offset) { _, level in
                Capsule()
                    .fill(.red)
                    .frame(width: 3, height: max(3, CGFloat(level) * 36))
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

#Preview {
    RecordingsView()
        .environment(AppState())
        .modelContainer(for: Recording.self, inMemory: true)
}
