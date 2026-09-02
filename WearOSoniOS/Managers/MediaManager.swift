import Combine
import Foundation
import MediaPlayer

final class MediaManager: NSObject, ObservableObject, @unchecked Sendable {
    static let shared = MediaManager()

    @Published private(set) var isPlaying = false
    @Published private(set) var currentTrack: MediaTrack?
    @Published private(set) var isMediaAvailable = false
    @Published private(set) var authorizationStatus = MPMediaLibrary.authorizationStatus()

    private let musicPlayer = MPMusicPlayerController.systemMusicPlayer
    private var updateTimer: Timer?
    private var lastSentFingerprint: String?
    private var lastSentDate: Date?

    struct MediaTrack: Identifiable, Equatable {
        let id: UInt64
        let title: String
        let artist: String?
        let album: String?
        let albumArt: Data?
        let duration: TimeInterval?
        let elapsedTime: TimeInterval
        let isPlaying: Bool

        var displayArtist: String { artist ?? "Unknown Artist" }
    }

    override private init() {
        super.init()
        if authorizationStatus == .authorized {
            startMonitoring()
        }
    }

    func requestAuthorization() async {
        let status = await withCheckedContinuation { continuation in
            MPMediaLibrary.requestAuthorization { continuation.resume(returning: $0) }
        }
        await MainActor.run {
            self.authorizationStatus = status
            if status == .authorized {
                self.startMonitoring()
            }
        }
    }

    private func startMonitoring() {
        guard updateTimer == nil else { return }
        musicPlayer.beginGeneratingPlaybackNotifications()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(playerStateChanged),
            name: .MPMusicPlayerControllerNowPlayingItemDidChange,
            object: musicPlayer
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(playerStateChanged),
            name: .MPMusicPlayerControllerPlaybackStateDidChange,
            object: musicPlayer
        )
        updateTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.updateNowPlayingInfo()
        }
        updateNowPlayingInfo()
    }

    @objc private func playerStateChanged() {
        DispatchQueue.main.async { [weak self] in
            self?.updateNowPlayingInfo()
        }
    }

    private func updateNowPlayingInfo() {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { [weak self] in self?.updateNowPlayingInfo() }
            return
        }
        guard authorizationStatus == .authorized else { return }
        guard let item = musicPlayer.nowPlayingItem else {
            if currentTrack != nil {
                currentTrack = nil
                isMediaAvailable = false
                isPlaying = false
                sendMediaClear()
            }
            return
        }

        let playing = musicPlayer.playbackState == .playing
        var artworkData: Data?
        if let artwork = item.artwork?.image(at: CGSize(width: 96, height: 96)) {
            artworkData = artwork.jpegData(compressionQuality: 0.65)
        }

        let track = MediaTrack(
            id: item.persistentID,
            title: item.title ?? "Unknown Track",
            artist: item.artist,
            album: item.albumTitle,
            albumArt: artworkData,
            duration: item.playbackDuration > 0 ? item.playbackDuration : nil,
            elapsedTime: max(0, musicPlayer.currentPlaybackTime),
            isPlaying: playing
        )

        currentTrack = track
        isMediaAvailable = true
        isPlaying = playing

        let fingerprint = "\(track.id)|\(track.title)|\(track.artist ?? "")|\(playing)"
        let updateIsDue = lastSentDate.map { Date().timeIntervalSince($0) >= 15 } ?? true
        if fingerprint != lastSentFingerprint || updateIsDue {
            lastSentFingerprint = fingerprint
            lastSentDate = Date()
            sendMediaUpdateToWatch(track)
        }
    }

    private func sendMediaUpdateToWatch(_ track: MediaTrack) {
        guard BluetoothManager.shared.hasActiveConnection else { return }
        try? BluetoothManager.shared.sendDataToConnectedWatch([
            "type": "media_update",
            "title": track.title,
            "artist": track.artist ?? "",
            "album": track.album ?? "",
            "duration": track.duration ?? 0,
            "elapsedTime": track.elapsedTime,
            "isPlaying": track.isPlaying,
            "albumArt": track.albumArt?.base64EncodedString() ?? "",
            "timestamp": Int64(Date().timeIntervalSince1970 * 1_000)
        ])
    }

    private func sendMediaClear() {
        guard BluetoothManager.shared.hasActiveConnection else { return }
        try? BluetoothManager.shared.sendDataToConnectedWatch(["type": "media_clear"])
    }

    func handlePlaybackCommandFromWatch(command: String) {
        DispatchQueue.main.async {
            guard self.authorizationStatus == .authorized else { return }
            switch command {
            case "play": self.musicPlayer.play()
            case "pause": self.musicPlayer.pause()
            case "next": self.musicPlayer.skipToNextItem()
            case "previous": self.musicPlayer.skipToPreviousItem()
            case "seek_forward": self.musicPlayer.currentPlaybackTime += 15
            case "seek_backward": self.musicPlayer.currentPlaybackTime = max(0, self.musicPlayer.currentPlaybackTime - 15)
            default:
                AppLogger.warning("Unknown Apple Music command: \(command)", category: .media)
            }
        }
    }

    deinit {
        updateTimer?.invalidate()
        NotificationCenter.default.removeObserver(self)
        musicPlayer.endGeneratingPlaybackNotifications()
    }
}
