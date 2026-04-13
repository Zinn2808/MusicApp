import Foundation
import Combine

@MainActor
class LibraryViewModel: ObservableObject {
    @Published var episodes: [Episode] = []

    // UI state
    @Published var searchText: String = ""
    enum Filter: String, CaseIterable, Identifiable {
        case all = "All"
        case downloaded = "Downloaded"
        case inProgress = "In Progress"
        case unplayed = "Unplayed"
        var id: String { rawValue }
    }
    @Published var selectedFilter: Filter = .all

    private let repo = PodcastRepository.shared

    // MARK: - Computed groups
    var downloadedEpisodes: [Episode] { episodes.filter { $0.isDownloaded } }
    var inProgressEpisodes: [Episode] { episodes.filter { $0.playedPosition > 0 && !$0.isPlayed } }
    var unplayedEpisodes: [Episode] { episodes.filter { !$0.isPlayed && $0.playedPosition == 0 } }

    var filteredEpisodes: [Episode] {
        var list = episodes
        switch selectedFilter {
        case .all: break
        case .downloaded: list = downloadedEpisodes
        case .inProgress: list = inProgressEpisodes
        case .unplayed: list = unplayedEpisodes
        }
        if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return list }
        let q = searchText.lowercased()
        return list.filter { $0.title.lowercased().contains(q) || $0.podcastID.lowercased().contains(q) }
    }

    func loadLibrary() async {
        do {
            // simple aggregation
            let podcasts = try await repo.fetchSubscribedPodcasts()
            var all: [Episode] = []
            for p in podcasts {
                let es = try await repo.fetchEpisodes(for: p)
                all.append(contentsOf: es)
            }
            // sort by published date desc
            episodes = all.sorted { ($0.publishedDate ?? Date.distantPast) > ($1.publishedDate ?? Date.distantPast) }
        } catch {
            print("Failed load library: \(error)")
            episodes = []
        }
    }

    // MARK: - Actions
    func markPlayed(_ episode: Episode) async {
        var copy = episode
        copy.isPlayed = true
        copy.playedPosition = copy.duration ?? copy.playedPosition
        do {
            try await repo.saveEpisode(copy)
            await loadLibrary()
        } catch {
            print("LibraryViewModel.markPlayed error: \(error)")
        }
    }

    func deleteLocal(_ episode: Episode) async {
        do {
            try await DownloadManager.shared.deleteLocalFile(episodeID: episode.id, fileURL: episode.localFileURL)
            var copy = episode
            copy.isDownloaded = false
            copy.localFileURL = nil
            try await repo.saveEpisode(copy)
            await loadLibrary()
        } catch {
            print("LibraryViewModel.deleteLocal error: \(error)")
        }
    }

    func download(_ episode: Episode) async {
        do {
            _ = try await DownloadManager.shared.download(url: episode.audioURL, episodeID: episode.id)
            // DownloadManager posts completion; reload attempt
            await loadLibrary()
        } catch {
            print("LibraryViewModel.download error: \(error)")
        }
    }
}
