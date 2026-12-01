import Foundation
import SwiftData
import Supabase

/// Gets a recording's transcript and sends it to Supabase:
/// 1. transcribes the audio on the iPhone (see Transcriber),
/// 2. uploads the audio file to Storage,  3. adds a row to the `memos` table with the transcript.
/// While it works, the recording's `uploadStatus` goes
/// "transcribing" → "uploading" → "done" (or "failed", with the reason in `lastError`).
enum MemoUploader {

    /// The row we add to the `memos` table. The names in quotes are the table's column names.
    private struct MemoRow: Encodable {
        let id: UUID
        let userID: UUID
        let audioPath: String
        let durationSeconds: Double
        let transcript: String
        let status: String
        let source: String
        let prompt: String?

        enum CodingKeys: String, CodingKey {
            case id
            case userID = "user_id"
            case audioPath = "audio_path"
            case durationSeconds = "duration_seconds"
            case transcript
            case status
            case source
            case prompt
        }
    }

    /// Runs every step. Safe to call again after a failure (that's what Retry does);
    /// a transcript that already exists isn't redone.
    static func process(_ recording: Recording, context: ModelContext) async {
        recording.lastError = nil

        do {
            // 1. Transcribe on the phone (works offline).
            if recording.transcript == nil {
                recording.uploadStatus = "transcribing"
                try? context.save()
                recording.transcript = try await Transcriber.transcribe(fileAt: recording.fileURL)
            }

            recording.uploadStatus = "uploading"
            try? context.save()

            let userID = try await SupabaseService.userID()

            // Storage path: "<user id>/<memo id>.m4a". Lowercase, because that's how
            // Supabase writes user ids, and the security rules compare them as text.
            let path = "\(userID.uuidString.lowercased())/\(recording.id.uuidString.lowercased()).m4a"

            // 2. Upload the audio file.
            let audio = try Data(contentsOf: recording.fileURL)
            try await SupabaseService.client.storage
                .from("audio")
                .upload(path, data: audio, options: FileOptions(contentType: "audio/mp4", upsert: true))

            // 3. Add (or, on a retry, replace) the memo's row, transcript included.
            let row = MemoRow(
                id: recording.id,
                userID: userID,
                audioPath: path,
                durationSeconds: recording.duration,
                transcript: recording.transcript ?? "",
                status: "transcribed",
                source: databaseName(for: recording.source),
                prompt: recording.prompt
            )
            try await SupabaseService.client.from("memos").upsert(row).execute()

            recording.uploadStatus = "done"
        } catch {
            print("Processing failed: \(error)")
            recording.lastError = friendlyMessage(for: error)
            recording.uploadStatus = "failed"
        }
        try? context.save()
    }

    /// Turns an error into a short sentence for the status label.
    private static func friendlyMessage(for error: Error) -> String {
        if let transcriberError = error as? Transcriber.TranscriberError {
            return transcriberError.localizedDescription
        }
        if (error as? URLError) != nil {
            return "No internet connection."
        }
        return "Something went wrong."
    }

    /// The database spells sources with underscores (idea_map), Swift uses camelCase (ideaMap).
    private static func databaseName(for source: RecordingSource) -> String {
        switch source {
        case .original: "original"
        case .question: "question"
        case .ideaMap: "idea_map"
        }
    }
}
