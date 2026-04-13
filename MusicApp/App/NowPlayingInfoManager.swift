import Foundation
import MediaPlayer
import UIKit

final class NowPlayingInfoManager {
    static let shared = NowPlayingInfoManager()

    private init() {}

    func updateNowPlaying(title: String, artist: String?, duration: TimeInterval?, elapsed: TimeInterval, artwork: UIImage?) {
        var info: [String: Any] = [:]
        info[MPMediaItemPropertyTitle] = title
        if let artist = artist { info[MPMediaItemPropertyArtist] = artist }
        if let duration = duration { info[MPMediaItemPropertyPlaybackDuration] = duration }
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = elapsed
        info[MPNowPlayingInfoPropertyPlaybackRate] = 1.0
        if let art = artwork {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: art.size) { _ in art }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    func clear() {
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }
}
