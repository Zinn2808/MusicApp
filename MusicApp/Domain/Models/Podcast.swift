import Foundation

struct Podcast: Identifiable, Codable, Equatable, Hashable {
    var id: String { feedURL.absoluteString }
    var title: String
    var author: String?
    var description: String?
    var artworkURL: URL?
    var feedURL: URL
    var categories: [String]
    var lastUpdated: Date?

    // Subscription settings
    var autoDownloadNewEpisodes: Bool = false

    // Equatable: compare by feed URL (unique id)
    static func == (lhs: Podcast, rhs: Podcast) -> Bool {
        return lhs.id == rhs.id
    }

    // Hashable: hash by id
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
