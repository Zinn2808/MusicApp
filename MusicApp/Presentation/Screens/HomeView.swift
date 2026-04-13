import SwiftUI

struct HomeView: View {
    @StateObject var vm = HomeViewModel()

    var body: some View {
        NavigationStack {
            List {
                Section("Subscribed") {
                    if vm.podcasts.isEmpty {
                        Text("No subscriptions yet. Add a feed in Search.")
                    }
                    ForEach(vm.podcasts) { p in
                        NavigationLink(value: p) {
                            HStack {
                                AsyncImage(url: p.artworkURL) { phase in
                                    switch phase {
                                    case .empty: ProgressView()
                                    case .success(let image): image.resizable().scaledToFit().frame(width: 60, height: 60).cornerRadius(8)
                                    case .failure: Image(systemName: "photo").resizable().frame(width: 60, height: 60)
                                    @unknown default: EmptyView()
                                    }
                                }
                                VStack(alignment: .leading) {
                                    Text(p.title).font(.headline)
                                    Text(p.author ?? "").font(.caption)
                                }
                            }
                        }
                    }
                }

                Section("Samples") {
                    ForEach(vm.sampleFeeds, id: \.self) { url in
                        Button(action: { vm.addSample(urlString: url) }) {
                            Text(url)
                        }
                    }
                }

                // Debug playback section
                Section("Playback Debug") {
                    Button("Play test remote MP3") {
                        // SoundHelix sample MP3
                        if let url = URL(string: "https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3") {
                            print("[HomeView] Playing test remote MP3: \(url)")
                            AudioPlayerManager.shared.play(url: url)
                        }
                    }

                    Button("Play first episode (if any)") {
                        Task {
                            guard let podcast = vm.podcasts.first else {
                                print("[HomeView] No subscribed podcasts")
                                return
                            }
                            do {
                                let episodes = try await PodcastRepository.shared.fetchEpisodes(for: podcast)
                                if let first = episodes.first {
                                    print("[HomeView] Playing first episode: \(first.title) -> \(first.audioURL)")
                                    AudioPlayerManager.shared.play(url: first.audioURL)
                                } else {
                                    print("[HomeView] No episodes parsed for podcast: \(podcast.title)")
                                }
                            } catch {
                                print("[HomeView] Failed to fetch episodes: \(error)")
                            }
                        }
                    }
                }
            }
            .navigationTitle("Home")
            .navigationDestination(for: Podcast.self) { podcast in
                PodcastDetailView(podcast: podcast)
            }
        }
    }
}
