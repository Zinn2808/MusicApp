import Foundation

struct PlaybackState: Codable {
    var episodeID: String
    var position: TimeInterval
    var duration: TimeInterval?
    var isPlaying: Bool
}
