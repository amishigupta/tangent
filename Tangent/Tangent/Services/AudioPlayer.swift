import AVFoundation
import Observation

/// Plays one recording at a time.
/// playingID tells the list which row should show a "stop" icon.
@Observable
final class AudioPlayer: NSObject, AVAudioPlayerDelegate {
    var playingID: UUID?

    @ObservationIgnored private var player: AVAudioPlayer?

    /// Tap once to play, tap the same recording again to stop.
    func toggle(_ recording: Recording) {
        if playingID == recording.id {
            stop()
            return
        }
        stop()
        do {
            try AudioRecorder.configureSession()
            let newPlayer = try AVAudioPlayer(contentsOf: recording.fileURL)
            newPlayer.delegate = self
            newPlayer.play()
            player = newPlayer
            playingID = recording.id
        } catch {
            print("Playback failed: \(error)")
        }
    }

    func stop() {
        player?.stop()
        player = nil
        playingID = nil
    }

    /// iOS calls this when a recording plays to the end.
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.player = nil
            self.playingID = nil
        }
    }
}
