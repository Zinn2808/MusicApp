import Foundation

protocol PodcastRepositoryProtocol {
    func fetchSubscribedPodcasts() async throws -> [Podcast]
    func subscribe(_ podcast: Podcast) async throws
    func unsubscribe(_ podcast: Podcast) async throws
    func saveEpisode(_ episode: Episode) async throws
    func fetchEpisodes(for podcast: Podcast) async throws -> [Episode]
}
