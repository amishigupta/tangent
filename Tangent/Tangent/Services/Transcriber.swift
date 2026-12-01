import Foundation
import Speech

/// Turns a recording into text using Apple's built-in speech recognition.
/// When the phone supports it (most recent iPhones do), this runs entirely on the iPhone:
/// it's free, works without internet, and the audio never leaves the phone for this step.
enum Transcriber {

    enum TranscriberError: LocalizedError {
        case notAllowed
        case unavailable

        var errorDescription: String? {
            switch self {
            case .notAllowed: "Speech recognition is turned off for Tangent. Turn it on in Settings."
            case .unavailable: "Speech recognition isn't available right now."
            }
        }
    }

    /// Returns the words spoken in the audio file ("" if nobody spoke).
    static func transcribe(fileAt url: URL) async throws -> String {
        guard await askPermission() else { throw TranscriberError.notAllowed }

        // Uses the phone's language setting, e.g. English (US).
        guard let recognizer = SFSpeechRecognizer(), recognizer.isAvailable else {
            throw TranscriberError.unavailable
        }

        let request = SFSpeechURLRecognitionRequest(url: url)
        request.addsPunctuation = true
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true   // stay on the phone
        }

        // Apple's API reports results through a callback, possibly several times.
        // This waits for the final result and hands it back exactly once.
        return try await withCheckedThrowingContinuation { continuation in
            var finished = false
            recognizer.recognitionTask(with: request) { result, error in
                guard !finished else { return }
                if let result, result.isFinal {
                    finished = true
                    continuation.resume(returning: result.bestTranscription.formattedString)
                } else if let error {
                    finished = true
                    // Apple reports "no speech detected" as an error; treat it as an empty transcript.
                    if (error as NSError).code == 1110 {
                        continuation.resume(returning: "")
                    } else {
                        continuation.resume(throwing: error)
                    }
                }
            }
        }
    }

    /// Asks for speech recognition permission. iOS only shows the popup the first time.
    private static func askPermission() async -> Bool {
        let status = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
        }
        return status == .authorized
    }
}
