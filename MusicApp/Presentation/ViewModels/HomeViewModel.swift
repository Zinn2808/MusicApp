import Foundation
import Combine

@MainActor
class HomeViewModel: ObservableObject {
    @Published var podcasts: [Podcast] = []
    let sampleFeeds = [
        "https://feeds.simplecast.com/54nAGcIl",
        "https://feeds.npr.org/510289/podcast.xml"
    ]

    private let repo: PodcastRepository
    private var podcastsUpdatedObserver: Any?

    init(repo: PodcastRepository = .shared) {
        self.repo = repo
        // observe repository updates and reload
        podcastsUpdatedObserver = NotificationCenter.default.addObserver(forName: .podcastsUpdated, object: nil, queue: .main) { [weak self] _ in
            guard let self = self else { return }
            Task { await self.load() }
        }
        Task { await load() }
    }

    deinit {
        if let token = podcastsUpdatedObserver {
            NotificationCenter.default.removeObserver(token)
        }
    }

    func load() async {
        do {
            podcasts = try await repo.fetchSubscribedPodcasts()
            print("[HomeViewModel] Loaded podcasts: \(podcasts.map { $0.title })")
        } catch {
            print("Failed to load podcasts: \(error)")
        }
    }

    func addSample(urlString: String) {
        Task {
            guard let url = URL(string: urlString) else { return }
            do {
                let parser = RSSFeedParser()
                let (podcast, _) = try await parser.parseFeed(from: url)
                try await repo.subscribe(podcast)
                await load()
            } catch {
                print("Failed add sample: \(error)")
            }
        }
    }
}
