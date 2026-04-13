import SwiftUI

struct PodcastDetailView: View {
    let podcast: Podcast
    @StateObject var vm: PodcastViewModel

    init(podcast: Podcast) {
        self.podcast = podcast
        _vm = StateObject(wrappedValue: PodcastViewModel(podcast: podcast))
    }

    var body: some View {
        VStack {
            AsyncImage(url: podcast.artworkURL) { phase in
                switch phase {
                case .empty: ProgressView()
                case .success(let image): image.resizable().scaledToFit().frame(height: 200).cornerRadius(8)
                case .failure: Image(systemName: "photo").frame(height: 200)
                @unknown default: EmptyView()
                }
            }

            HStack {
                VStack(alignment: .leading) {
                    Text(podcast.title).font(.title2).bold()
                    Text(podcast.author ?? "").font(.caption)
                }
                Spacer()
                Button(vm.isSubscribed ? "Unsubscribe" : "Subscribe") {
                    Task { await vm.toggleSubscription() }
                }
            }
            .padding()

            List {
                ForEach(vm.episodes) { e in
                    EpisodeRowView(episode: e, onPlay: {
                        Task { await PlayerViewModel.shared.play(episode: e) }
                    }, onDownload: {
                        Task {
                            do {
                                let _ = try await DownloadManager.shared.download(url: e.audioURL, episodeID: e.id)
                            } catch {
                                print("Download error: \(error)")
                            }
                        }
                    }, onDeleteLocal: {
                        Task {
                            do {
                                // If currently playing this episode, stop playback before removing file
                                if let current = PlayerViewModel.shared.currentEpisode, current.id == e.id {
                                    PlayerViewModel.shared.togglePlayPause() // pause
                                }
                                try await DownloadManager.shared.deleteLocalFile(episodeID: e.id, fileURL: e.localFileURL)
                                // update repository: mark episode as not downloaded
                                var copy = e
                                copy.isDownloaded = false
                                copy.localFileURL = nil
                                try await PodcastRepository.shared.saveEpisode(copy)
                                // refresh UI
                                await vm.loadEpisodes()
                            } catch {
                                print("Delete local file error: \(error)")
                            }
                        }
                    })
                }
            }
        }
        .navigationTitle(podcast.title)
        .task { await vm.loadEpisodes() }
        .onReceive(NotificationCenter.default.publisher(for: .downloadCompleted)) { _ in
            Task { await vm.loadEpisodes() }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("DownloadManager.Deleted"))) { _ in
            Task { await vm.loadEpisodes() }
        }
    }
}
