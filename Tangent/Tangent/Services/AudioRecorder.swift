import AVFoundation
import Observation

/// Records the microphone to an .m4a file.
/// The Recordings screen calls start() and stop(), and reads
/// isRecording, elapsed and levels to draw the timer and level meter.
@Observable
final class AudioRecorder {
    // What the screen shows
    var isRecording = false
    var elapsed: TimeInterval = 0
    var levels: [Float] = []          // recent loudness values, 0 (silent) to 1 (loud)
    var permissionDenied = false
    var errorMessage: String?

    /// Called when a recording is finished and long enough to keep:
    /// (id, file name, duration in seconds). The screen uses it to save a Recording.
    @ObservationIgnored var onFinished: ((UUID, String, TimeInterval) -> Void)?

    @ObservationIgnored private var recorder: AVAudioRecorder?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var currentID: UUID?
    @ObservationIgnored private var currentURL: URL?

    init() {
        // If a phone call (or Siri, or an alarm) interrupts us, stop and save what we have.
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification, object: nil, queue: .main
        ) { [weak self] note in
            let rawType = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            guard rawType == AVAudioSession.InterruptionType.began.rawValue else { return }
            MainActor.assumeIsolated { self?.stop() }
        }
    }

    /// Tells iOS we want to use the mic and the speaker.
    /// Shared with AudioPlayer so playback comes out of the loud speaker.
    static func configureSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try session.setActive(true)
    }

    func start() async {
        errorMessage = nil

        // Ask for the microphone. iOS only shows the popup the first time.
        let granted = await AVAudioApplication.requestRecordPermission()
        guard granted else {
            permissionDenied = true
            return
        }
        permissionDenied = false

        let id = UUID()
        let url = URL.documentsDirectory.appendingPathComponent("\(id.uuidString).m4a")
        // AAC audio in an .m4a file, mono, 44.1 kHz (from the Technical spec).
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        do {
            try Self.configureSession()
            let newRecorder = try AVAudioRecorder(url: url, settings: settings)
            newRecorder.isMeteringEnabled = true
            guard newRecorder.record() else {
                errorMessage = "Couldn't start recording. Try again."
                return
            }
            recorder = newRecorder
            currentID = id
            currentURL = url
            isRecording = true
            elapsed = 0
            levels = []
            startTimer()
        } catch {
            errorMessage = "Couldn't start recording: \(error.localizedDescription)"
        }
    }

    func stop() {
        guard let recorder, let id = currentID, let url = currentURL else { return }
        recorder.stop()
        timer?.invalidate()
        timer = nil
        self.recorder = nil
        currentID = nil
        currentURL = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)

        // Measure the real length of the saved file.
        let duration = (try? AVAudioPlayer(contentsOf: url).duration) ?? elapsed
        elapsed = 0
        levels = []

        // Recordings under one second are almost always accidental taps: throw them away.
        if duration < 1 {
            try? FileManager.default.removeItem(at: url)
            return
        }
        onFinished?(id, url.lastPathComponent, duration)
    }

    /// 20 times a second: update the timer and the level meter.
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    private func tick() {
        guard let recorder else { return }
        recorder.updateMeters()
        elapsed = recorder.currentTime
        // averagePower is in decibels: about -160 (silence) to 0 (loudest).
        // Map -50...0 dB onto 0...1 so normal speech fills the meter nicely.
        let power = recorder.averagePower(forChannel: 0)
        let level = max(0, min(1, (power + 50) / 50))
        levels.append(level)
        if levels.count > 40 { levels.removeFirst() }
    }
}
