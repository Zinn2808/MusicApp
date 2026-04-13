import Foundation
import Combine

@MainActor
class PodcastViewModel: ObservableObject {
    @Published var episodes: [Episode] = []
    @Published var isSubscribed: Bool = false

    let podcast: Podcast
    private let repo: PodcastRepository

    init(podcast: Podcast, repo: PodcastRepository = .shared) {
        self.podcast = podcast
        self.repo = repo
    }

    func loadEpisodes() async {
        do {
            episodes = try await repo.fetchEpisodes(for: podcast)
            // mark downloaded state
            for i in episodes.indices {
                if let local = DownloadManager.shared.localFileURL(for: episodes[i].id) {
                    episodes[i].isDownloaded = true
                    episodes[i].localFileURL = local
                } else {
                    episodes[i].isDownloaded = false
                    episodes[i].localFileURL = nil
                }
            }
            // set subscription state
            let list = try await repo.fetchSubscribedPodcasts()
            isSubscribed = list.contains(podcast)
        } catch {
            print("Error loading episodes: \(error)")
        }
    }

    func toggleSubscription() async {
        do {
            if isSubscribed {
                try await repo.unsubscribe(podcast)
            } else {
                try await repo.subscribe(podcast)
            }
            isSubscribed.toggle()
        } catch {
            print("Subscription error: \(error)")
        }
    }

    func playEpisode(_ episode: Episode) {
        Task {
            await PlayerViewModel.shared.play(episode: episode)
        }
    }
}
