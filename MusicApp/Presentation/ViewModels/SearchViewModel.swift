import Foundation
import Combine

@MainActor
class SearchViewModel: ObservableObject {
    @Published var previewPodcast: Podcast?
    @Published var isLoading: Bool?
    @Published var errorMessage: String?

    private let parser = RSSFeedParser()
    private let repo = PodcastRepository.shared

    func preview(urlString: String) async {
        isLoading = true
        defer { isLoading = false }
        do {
            guard let url = URL(string: urlString) else { throw AppError.invalidURL }
            let (podcast, _) = try await parser.parseFeed(from: url)
            previewPodcast = podcast
        } catch {
            errorMessage = (error as? AppError)?.errorDescription ?? error.localizedDescription
        }
    }

    func subscribePreview() async {
        guard let podcast = previewPodcast else { return }
        do {
            try await repo.subscribe(podcast)
            // debug: fetch and log current subscriptions
            let list = try await repo.fetchSubscribedPodcasts()
            print("[SearchViewModel] After subscribe, repository has \(list.count) podcasts: \(list.map { $0.title })")
            previewPodcast = nil
        } catch {
            errorMessage = (error as? AppError)?.errorDescription ?? error.localizedDescription
        }
    }
}
