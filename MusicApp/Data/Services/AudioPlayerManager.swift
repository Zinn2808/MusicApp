import Foundation
import AVFoundation
import MediaPlayer

protocol AudioPlayerDelegate: AnyObject {
    func audioPlayerDidUpdateState(_ state: AudioPlayerState)
}

struct AudioPlayerState {
    var isPlaying: Bool
    var currentTime: TimeInterval
    var duration: TimeInterval?
    var rate: Float
}

final class AudioPlayerManager: NSObject {
    static let shared = AudioPlayerManager()

    private let player = AVPlayer()
    weak var delegate: AudioPlayerDelegate?

    private var timeObserver: Any?
    private var desiredRate: Float = 1.0

    override init() {
        super.init()
        setupObservers()
    }

    deinit {
        if let token = timeObserver {
            player.removeTimeObserver(token)
        }
        NotificationCenter.default.removeObserver(self)
    }

    private func setupObservers() {
        NotificationCenter.default.addObserver(self, selector: #selector(itemDidPlayToEnd(_:)), name: .AVPlayerItemDidPlayToEndTime, object: nil)
        // time observer
        timeObserver = player.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.5, preferredTimescale: 2), queue: .main) { [weak self] time in
            guard let self = self else { return }
            let durationSeconds = self.player.currentItem?.duration.seconds
            let duration: TimeInterval? = (durationSeconds == nil || durationSeconds!.isNaN || durationSeconds!.isInfinite) ? nil : durationSeconds
            let state = AudioPlayerState(isPlaying: self.player.timeControlStatus == .playing, currentTime: time.seconds, duration: duration, rate: self.player.rate)
            self.delegate?.audioPlayerDidUpdateState(state)
        }
    }

    // MARK: - Read-only properties
    var isPlaying: Bool { player.timeControlStatus == .playing }
    var currentTime: TimeInterval { player.currentTime().seconds }
    var duration: TimeInterval? { let d = player.currentItem?.duration.seconds; return (d == nil || d!.isNaN || d!.isInfinite) ? nil : d }
    var rate: Float { player.rate }

    // MARK: - Playback controls
    func play(url: URL) {
        let item = AVPlayerItem(url: url)
        player.replaceCurrentItem(with: item)
        // activate audio session
        AudioSessionManager.shared.activateForPlayback()
        // try to respect desiredRate
        player.play()
        if desiredRate != 1.0 {
            player.rate = desiredRate
        }
        // notify play started
        NotificationCenter.default.post(name: .audioPlaybackStarted, object: nil)
    }

    func playLocal(url: URL) {
        play(url: url)
    }

    func pause() {
        player.pause()
        NotificationCenter.default.post(name: .audioPlaybackPaused, object: nil)
    }

    func togglePlayPause() {
        if player.timeControlStatus == .playing {
            pause()
        } else {
            player.play()
            if desiredRate != 1.0 {
                player.rate = desiredRate
            }
        }
    }

    func seek(to time: TimeInterval, completion: ((Bool) -> Void)? = nil) {
        let cm = CMTime(seconds: time, preferredTimescale: 600)
        player.seek(to: cm, toleranceBefore: .zero, toleranceAfter: .zero) { ok in
            completion?(ok)
        }
    }

    func skip(by seconds: TimeInterval) {
        let new = max(0, player.currentTime().seconds + seconds)
        seek(to: new)
    }

    func setRate(_ rate: Float) {
        desiredRate = rate
        // If currently playing, apply immediately
        if player.timeControlStatus == .playing {
            player.rate = rate
        }
    }

    func resume() {
        if player.currentItem != nil {
            player.play()
            if desiredRate != 1.0 {
                player.rate = desiredRate
            }
            NotificationCenter.default.post(name: .audioPlaybackStarted, object: nil)
        }
    }

    // Provide an async sequence of AudioPlayerState for callers that prefer async/await
    func stateSequence() -> AsyncStream<AudioPlayerState> {
        AsyncStream { continuation in
            // initial value
            continuation.yield(AudioPlayerState(isPlaying: self.isPlaying, currentTime: self.currentTime, duration: self.duration, rate: self.rate))
            // timer to poll state regularly
            let timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                continuation.yield(AudioPlayerState(isPlaying: self.isPlaying, currentTime: self.currentTime, duration: self.duration, rate: self.rate))
            }
            // ensure timer runs on main run loop
            RunLoop.main.add(timer, forMode: .common)
            continuation.onTermination = { _ in
                timer.invalidate()
            }
        }
    }

    // MARK: - Helpers
    @objc private func itemDidPlayToEnd(_ n: Notification) {
        delegate?.audioPlayerDidUpdateState(AudioPlayerState(isPlaying: false, currentTime: 0, duration: duration, rate: player.rate))
    }
}

// Notification names for app-level coordination
extension Notification.Name {
    static let audioPlaybackStarted = Notification.Name("AudioPlayerManager.PlaybackStarted")
    static let audioPlaybackPaused = Notification.Name("AudioPlayerManager.PlaybackPaused")
}
