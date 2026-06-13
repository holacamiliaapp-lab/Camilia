import Foundation
import AVFoundation

/// Bóveda de voz: el usuario graba un mensaje tras superar un antojo
/// y lo escucha al inicio del siguiente SOS. Los audios se guardan
/// SOLO en el dispositivo (Documents/voice_vault), nunca se suben.
@MainActor
final class VoiceVaultService: NSObject, ObservableObject {
    static let shared = VoiceVaultService()

    @Published var isRecording = false
    @Published var isPlaying = false
    @Published var recordingSecondsLeft = 20
    @Published var hasConsented: Bool {
        didSet { UserDefaults.standard.set(hasConsented, forKey: consentKey) }
    }

    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var recordingTimer: Timer?
    private let consentKey = "voiceVaultConsent"
    private let maxRecordingSeconds = 20

    private var vaultDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("voice_vault", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private override init() {
        hasConsented = UserDefaults.standard.bool(forKey: consentKey)
        super.init()
    }

    // MARK: - Estado

    var recordings: [URL] {
        let files = (try? FileManager.default.contentsOfDirectory(
            at: vaultDirectory,
            includingPropertiesForKeys: [.creationDateKey]
        )) ?? []
        return files
            .filter { $0.pathExtension == "m4a" }
            .sorted { url1, url2 in
                let d1 = (try? url1.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? .distantPast
                let d2 = (try? url2.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? .distantPast
                return d1 > d2
            }
    }

    var hasRecordings: Bool { !recordings.isEmpty }

    // MARK: - Grabación

    func startRecording() async {
        let granted = await AVAudioApplication.requestRecordPermission()
        guard granted else { return }

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try? session.setActive(true)

        let url = vaultDirectory.appendingPathComponent("victory_\(Int(Date().timeIntervalSince1970)).m4a")
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue,
        ]

        recorder = try? AVAudioRecorder(url: url, settings: settings)
        recorder?.record(forDuration: TimeInterval(maxRecordingSeconds))
        isRecording = true
        recordingSecondsLeft = maxRecordingSeconds

        recordingTimer?.invalidate()
        recordingTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.recordingSecondsLeft -= 1
                if self.recordingSecondsLeft <= 0 {
                    self.stopRecording()
                }
            }
        }
    }

    func stopRecording() {
        recordingTimer?.invalidate()
        recorder?.stop()
        recorder = nil
        isRecording = false
    }

    func discardLastRecording() {
        stopRecording()
        if let last = recordings.first {
            try? FileManager.default.removeItem(at: last)
        }
    }

    // MARK: - Reproducción

    /// Reproduce el mensaje más reciente de la bóveda.
    func playLatest() {
        guard let url = recordings.first else { return }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default)
        try? session.setActive(true)

        player = try? AVAudioPlayer(contentsOf: url)
        player?.delegate = self
        player?.play()
        isPlaying = true
    }

    func stopPlayback() {
        player?.stop()
        player = nil
        isPlaying = false
    }

    // MARK: - GDPR

    func deleteAll() {
        stopPlayback()
        for url in recordings {
            try? FileManager.default.removeItem(at: url)
        }
    }
}

extension VoiceVaultService: AVAudioPlayerDelegate {
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.isPlaying = false
        }
    }
}
