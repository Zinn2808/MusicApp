import Foundation
import Combine

@MainActor
class LibraryViewModel: ObservableObject {
    @Published var episodes: [Episode] = []

    private let repo = PodcastRepository.shared

    func loadLibrary() async {
        do {
            // simple aggregation
            let podcasts = try await repo.fetchSubscribedPodcasts()
            var all: [Episode] = []
            for p in podcasts {
                let es = try await repo.fetchEpisodes(for: p)
                all.append(contentsOf: es)
            }
            episodes = all.sorted { ($0.publishedDate ?? Date()) > ($1.publishedDate ?? Date()) }
        } catch {
            print("Failed load library: \(error)")
        }
    }
}
