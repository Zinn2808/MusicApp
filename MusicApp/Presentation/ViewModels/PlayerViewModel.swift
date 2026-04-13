import Foundation
import Combine
import AVFoundation
import UIKit
import MediaPlayer

@MainActor
class PlayerViewModel: ObservableObject {
    static let shared = PlayerViewModel()

    @Published var currentEpisode: Episode?
    @Published var isPlaying: Bool = false
    @Published var playbackPosition: TimeInterval = 0
    @Published var duration: TimeInterval? = nil
    @Published var playbackRate: Float = 1.0
    @Published var floatingVisible: Bool = true // controls whether the floating mini-player is shown

    // Favorites store (simple UserDefaults-backed set of episode IDs)
    @Published private(set) var favorites: Set<String> = []

    var isCurrentFavorite: Bool {
        guard let id = currentEpisode?.id else { return false }
        return favorites.contains(id)
    }

    private let player = AudioPlayerManager.shared
    private var progressTimer: Timer?

    init() {
        player.delegate = self
        startObservers()
        loadFavorites()
        // Remote commands
        RemoteCommandCenterManager.shared.setupCommands(playHandler: { [weak self] in self?.player.resume() }, pauseHandler: { [weak self] in self?.player.pause() }, nextHandler: { /* TODO */ }, prevHandler: { /* TODO */ }, seekHandler: { _ in return .success })
        // audio session notifications
        NotificationCenter.default.addObserver(self, selector: #selector(handleInterruptionBegan), name: .audioInterruptionBegan, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleInterruptionEnded(_:)), name: .audioInterruptionEnded, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleRouteUnplugged), name: .audioRouteChangedOldDeviceUnavailable, object: nil)
        // download completion -> update episode metadata
        NotificationCenter.default.addObserver(self, selector: #selector(handleDownloadCompleted(_:)), name: .downloadCompleted, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleDownloadDeleted(_:)), name: Notification.Name("DownloadManager.Deleted"), object: nil)
    }

    func startObservers() {
        // Rely on delegate callbacks from AudioPlayerManager which are sent regularly
        // Initialize with current player state
        Task { @MainActor in
            self.isPlaying = player.isPlaying
            self.playbackPosition = player.currentTime
            self.duration = player.duration
            self.playbackRate = player.rate
        }
    }

    func play(episode: Episode) async {
        currentEpisode = episode
        // ensure floating mini-player is visible when a new episode is played
        floatingVisible = true

        // Check repository for any local file updated after download
        if let local = await PodcastRepository.shared.localFileURL(forEpisodeID: episode.id) {
            // confirm file exists
            if FileManager.default.fileExists(atPath: local.path) {
                print("[PlayerViewModel] Found local file for episode \(episode.id): \(local.path). Playing local.")
                // update currentEpisode metadata
                currentEpisode?.isDownloaded = true
                currentEpisode?.localFileURL = local
                player.playLocal(url: local)
                startSavingProgress()
                // update now playing
                DispatchQueue.global().async {
                    var image: UIImage? = nil
                    if let url = episode.artworkURL, let data = try? Data(contentsOf: url), let img = UIImage(data: data) { image = img }
                    NowPlayingInfoManager.shared.updateNowPlaying(title: episode.title, artist: nil, duration: episode.duration, elapsed: 0, artwork: image)
                }
                return
            } else {
                print("[PlayerViewModel] Repository returned local URL but file not found at path: \(local.path). Falling back to streaming.")
            }
        }

        // fallback to streaming URL
        print("[PlayerViewModel] Playing remote URL: \(episode.audioURL.absoluteString)")
        player.play(url: episode.audioURL)
        startSavingProgress()
        // update now playing
        DispatchQueue.global().async {
            var image: UIImage? = nil
            if let url = episode.artworkURL, let data = try? Data(contentsOf: url), let img = UIImage(data: data) { image = img }
            NowPlayingInfoManager.shared.updateNowPlaying(title: episode.title, artist: nil, duration: episode.duration, elapsed: 0, artwork: image)
        }
    }

    func play(url: URL) {
        player.play(url: url)
    }

    func togglePlayPause() {
        player.togglePlayPause()
    }

    func seek(by seconds: TimeInterval) {
        let new = max(0, (playbackPosition + seconds))
        player.seek(to: new)
    }

    func seekTo(_ time: TimeInterval) {
        player.seek(to: time)
    }

    func setRate(_ rate: Float) {
        playbackRate = rate
        player.setRate(rate)
    }

    private func startSavingProgress() {
        stopSavingProgress()
        progressTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            guard let self = self, let ep = self.currentEpisode else { return }
            // save playback position to repo
            var copy = ep
            copy.playedPosition = self.playbackPosition
            Task { try? await PodcastRepository.shared.saveEpisode(copy) }
        }
        RunLoop.main.add(progressTimer!, forMode: .common)
    }

    private func stopSavingProgress() {
        progressTimer?.invalidate()
        progressTimer = nil
    }

    @objc private func handleInterruptionBegan() {
        // pause playback
        player.pause()
    }

    @objc private func handleInterruptionEnded(_ n: Notification) {
        if let opts = n.object as? AVAudioSession.InterruptionOptions {
            if opts.contains(.shouldResume) {
                player.resume()
            }
        } else {
            // no info provided, try to resume
            player.resume()
        }
    }

    @objc private func handleRouteUnplugged() {
        // pause on unplug
        player.pause()
    }

    @objc private func handleDownloadCompleted(_ n: Notification) {
        // update current episode if matches
        if let model = n.object as? DownloadTaskModel, let ep = currentEpisode, ep.id == model.episodeID {
            currentEpisode?.isDownloaded = true
            currentEpisode?.localFileURL = model.localFilePath != nil ? URL(fileURLWithPath: model.localFilePath!) : nil
        }
    }

    @objc private func handleDownloadDeleted(_ n: Notification) {
        // if deleted affects current episode, clear localFileURL and pause playback
        if let info = n.object as? [String: Any], let episodeID = info["episodeID"] as? String {
            if let ep = currentEpisode, ep.id == episodeID {
                // clear local info and pause
                currentEpisode?.isDownloaded = false
                currentEpisode?.localFileURL = nil
                player.pause()
                isPlaying = false
                // also clear now playing artwork if desired
                NowPlayingInfoManager.shared.clear()
            }
        }
    }

    /// Hide floating mini-player but keep playback running.
    func closeFloating() {
        floatingVisible = false
    }

    // MARK: - Favorites
    private let favoritesKey = "MusicApp.Favorites"

    private func loadFavorites() {
        if let arr = UserDefaults.standard.array(forKey: favoritesKey) as? [String] {
            favorites = Set(arr)
        } else {
            favorites = []
        }
    }

    private func saveFavorites() {
        UserDefaults.standard.set(Array(favorites), forKey: favoritesKey)
    }

    func toggleFavorite(for episode: Episode) {
        if favorites.contains(episode.id) {
            favorites.remove(episode.id)
        } else {
            favorites.insert(episode.id)
        }
        saveFavorites()
        // update currentEpisode binding if needed
        if let ep = currentEpisode, ep.id == episode.id {
            // trigger change
            currentEpisode = ep
        }
    }

    func toggleCurrentFavorite() {
        guard let ep = currentEpisode else { return }
        toggleFavorite(for: ep)
    }
}

extension PlayerViewModel: AudioPlayerDelegate {
    func audioPlayerDidUpdateState(_ state: AudioPlayerState) {
        Task { @MainActor in
            self.isPlaying = state.isPlaying
            self.playbackPosition = state.currentTime
            self.duration = state.duration
            self.playbackRate = state.rate
        }
    }
}
