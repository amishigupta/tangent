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
                    List {
                        ForEach(recordings) { recording in
                            row(for: recording)
                        }
                        .onDelete(perform: delete)
                    }
                    .listStyle(.plain)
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
            if !isRecording { appState.recordingPrompt = nil }
        }
    }

    // MARK: - List row

    private func row(for recording: Recording) -> some View {
        Button {
            player.toggle(recording)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(recording.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.headline)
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
        .padding(.vertical, 4)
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
                    appState.recordingPrompt = nil   // a plain recording, not answering a prompt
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

    private func save(id: UUID, fileName: String, duration: TimeInterval) {
        let recording = Recording(id: id, fileName: fileName, duration: duration)
        modelContext.insert(recording)
        try? modelContext.save()
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            let recording = recordings[index]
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
