import Foundation
import SwiftData

/// Where a recording was made. Used by the filter on the Recordings tab.
enum RecordingSource: String, CaseIterable, Identifiable {
    case original    // the big red button on the Recordings tab
    case question    // a "Record next" question from the Thinking partner
    case ideaMap     // the record button on an idea's screen, next to the mind map

    var id: String { rawValue }

    var label: String {
        switch self {
        case .original: "Original"
        case .question: "Questions"
        case .ideaMap: "Idea map"
        }
    }
}

/// One saved voice memo on the phone.
/// SwiftData stores these in the phone's local database; the audio itself
/// lives in a separate .m4a file in the app's Documents folder.
@Model
final class Recording {
    @Attribute(.unique) var id: UUID
    var fileName: String        // e.g. "3F2A...C1.m4a"
    var createdAt: Date
    var duration: TimeInterval  // in seconds
    var uploadStatus: String    // "local", "uploading", "uploaded", "transcribing", "done" or "failed"
    var transcript: String?     // filled in by the transcribe Edge Function
    var lastError: String?      // why the last attempt failed, e.g. "Daily AI limit reached"
    var ideaID: UUID?           // set when recorded from an idea's screen or a question, so it skips "which idea?"
    var prompt: String?         // the Thinking partner question this memo answers, if any
    var sourceRaw: String = RecordingSource.original.rawValue   // stored as text; use `source` below

    init(id: UUID, fileName: String, createdAt: Date = .now, duration: TimeInterval, uploadStatus: String = "local",
         ideaID: UUID? = nil, prompt: String? = nil, source: RecordingSource = .original) {
        self.id = id
        self.fileName = fileName
        self.createdAt = createdAt
        self.duration = duration
        self.uploadStatus = uploadStatus
        self.ideaID = ideaID
        self.prompt = prompt
        self.sourceRaw = source.rawValue
    }

    /// Where this recording was made.
    var source: RecordingSource {
        RecordingSource(rawValue: sourceRaw) ?? .original
    }

    /// Where this recording's audio file sits on the phone.
    var fileURL: URL {
        URL.documentsDirectory.appendingPathComponent(fileName)
    }
}

extension TimeInterval {
    /// Formats seconds as a clock, e.g. 75 -> "1:15".
    var clockString: String {
        let total = Int(self.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
