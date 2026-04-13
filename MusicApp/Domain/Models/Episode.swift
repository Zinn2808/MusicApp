import Foundation

struct Episode: Identifiable, Codable, Equatable {
    let id: String
    let podcastID: String
    let title: String
    let author: String?
    let summary: String?
    let publishedDate: Date?
    let duration: TimeInterval?
    let audioURL: URL
    let artworkURL: URL?
    var isDownloaded: Bool = false
    var localFileURL: URL?
    var playedPosition: TimeInterval = 0
    var isPlayed: Bool = false

    // helper
    var formattedDuration: String {
        guard let duration else { return "--:--" }
        let ti = Int(duration)
        let seconds = ti % 60
        let minutes = (ti / 60) % 60
        let hours = ti / 3600
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
}
