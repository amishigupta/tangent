import Foundation
import SwiftData
import Supabase

/// Sends a recording to Supabase: the audio file to Storage, then a row to the `memos` table.
/// While it works, the recording's `uploadStatus` goes "uploading" → "uploaded" (or "failed").
enum MemoUploader {

    /// The row we add to the `memos` table. The names in quotes are the table's column names.
    private struct MemoRow: Encodable {
        let id: UUID
        let userID: UUID
        let audioPath: String
        let durationSeconds: Double
        let status: String
        let source: String
        let prompt: String?

        enum CodingKeys: String, CodingKey {
            case id
            case userID = "user_id"
            case audioPath = "audio_path"
            case durationSeconds = "duration_seconds"
            case status
            case source
            case prompt
        }
    }

    static func upload(_ recording: Recording, context: ModelContext) async {
        recording.uploadStatus = "uploading"
        try? context.save()

        do {
            let userID = try await SupabaseService.userID()

            // Storage path: "<user id>/<memo id>.m4a". Lowercase, because that's how
            // Supabase writes user ids, and the security rules compare them as text.
            let path = "\(userID.uuidString.lowercased())/\(recording.id.uuidString.lowercased()).m4a"

            // 1. Upload the audio file.
            let audio = try Data(contentsOf: recording.fileURL)
            try await SupabaseService.client.storage
                .from("audio")
                .upload(path, data: audio, options: FileOptions(contentType: "audio/mp4", upsert: true))

            // 2. Add (or, on a retry, replace) the memo's row.
            let row = MemoRow(
                id: recording.id,
                userID: userID,
                audioPath: path,
                durationSeconds: recording.duration,
                status: "uploaded",
                source: databaseName(for: recording.source),
                prompt: recording.prompt
            )
            try await SupabaseService.client.from("memos").upsert(row).execute()

            recording.uploadStatus = "uploaded"
        } catch {
            print("Upload failed: \(error)")
            recording.uploadStatus = "failed"
        }
        try? context.save()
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
