import Foundation

protocol FeedParsingServiceProtocol {
    func parseFeed(from url: URL) async throws -> (podcast: Podcast, episodes: [Episode])
}
