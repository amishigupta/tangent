import Foundation
import SwiftData

/// One saved voice memo on the phone.
/// SwiftData stores these in the phone's local database; the audio itself
/// lives in a separate .m4a file in the app's Documents folder.
@Model
final class Recording {
    @Attribute(.unique) var id: UUID
    var fileName: String        // e.g. "3F2A...C1.m4a"
    var createdAt: Date
    var duration: TimeInterval  // in seconds
    var uploadStatus: String    // "local" for now; Phase 3 adds upload states

    init(id: UUID, fileName: String, createdAt: Date = .now, duration: TimeInterval, uploadStatus: String = "local") {
        self.id = id
        self.fileName = fileName
        self.createdAt = createdAt
        self.duration = duration
        self.uploadStatus = uploadStatus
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
