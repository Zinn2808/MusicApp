import SwiftUI

struct LibraryView: View {
    @StateObject var vm = LibraryViewModel()
    @StateObject var player = PlayerViewModel.shared
    @State private var activeEpisode: Episode? = nil

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search + filter
                HStack(spacing: 12) {
                    TextField("Search episodes or podcast", text: $vm.searchText)
                        .textFieldStyle(.roundedBorder)
                        .padding(.horizontal)
                    Picker("Filter", selection: $vm.selectedFilter) {
                        ForEach(LibraryViewModel.Filter.allCases) { f in
                            Text(f.rawValue).tag(f)
                        }
                    }
                    .pickerStyle(.menu)
                    .padding(.trailing)
                }
                .padding(.vertical, 8)

                List {
                    // Sections
                    if !vm.downloadedEpisodes.isEmpty {
                        Section(header: Text("Downloaded")) {
                            ForEach(vm.filteredEpisodes.filter { $0.isDownloaded }) { e in
                                episodeCard(e)
                            }
                        }
                    }

                    if !vm.inProgressEpisodes.isEmpty {
                        Section(header: Text("In Progress")) {
                            ForEach(vm.filteredEpisodes.filter { $0.playedPosition > 0 && !$0.isPlayed }) { e in
                                episodeCard(e)
                            }
                        }
                    }

                    Section(header: Text("All Episodes")) {
                        ForEach(vm.filteredEpisodes) { e in
                            episodeCard(e)
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
            .navigationTitle("Library")
            .task { await vm.loadLibrary() }
            .refreshable { await vm.loadLibrary() }
            .sheet(item: $activeEpisode) { ep in
                PlayerView(viewModel: PlayerViewModel.shared)
            }
        }
    }

    @ViewBuilder
    private func episodeCard(_ e: Episode) -> some View {
        let playedFraction = (e.duration ?? 0) > 0 ? min(1.0, (e.playedPosition / (e.duration ?? 1.0))) : 0

        Button(action: {
            Task {
                await PlayerViewModel.shared.play(episode: e)
                activeEpisode = e
            }
        }) {
            HStack(spacing: 12) {
                AsyncImage(url: e.artworkURL) { phase in
                    switch phase {
                    case .empty:
                        Color.gray.opacity(0.12)
                            .frame(width: 68, height: 68)
                            .cornerRadius(10)
                    case .success(let img):
                        img.resizable().scaledToFill().frame(width: 68, height: 68).cornerRadius(10).clipped()
                    case .failure:
                        Image(systemName: "music.note.list")
                            .resizable().scaledToFit().frame(width: 36, height: 36).foregroundColor(.secondary)
                            .frame(width:68, height:68).background(Color.gray.opacity(0.08)).cornerRadius(10)
                    @unknown default: EmptyView()
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(e.title).font(.subheadline).fontWeight(.semibold).lineLimit(2)
                    HStack(spacing: 8) {
                        Text(e.podcastID).font(.caption).foregroundColor(.secondary).lineLimit(1)
                        Text(e.publishedDate?.formatted(date: .abbreviated, time: .omitted) ?? "").font(.caption2).foregroundColor(.secondary)
                    }

                    if playedFraction > 0 {
                        ProgressView(value: playedFraction) {
                            Text(playedFraction >= 0.999 ? "Completed" : "Progress")
                        }
                        .progressViewStyle(.linear)
                        .tint(.accentColor)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 8) {
                    Text(e.formattedDuration).font(.caption2).foregroundColor(.secondary)
                    Button(action: {
                        Task { await PlayerViewModel.shared.play(episode: e) }
                    }) {
                        Image(systemName: "play.fill")
                            .foregroundColor(.white)
                            .padding(8)
                            .background(Circle().fill(Color.accentColor))
                    }
                }
            }
            .padding(10)
            .background(.ultraThinMaterial)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.08), radius: 6, x: 0, y: 2)
        }
        .buttonStyle(PlainButtonStyle())
        .padding(.vertical, 4)
        .contextMenu {
            Button(action: { Task { await vm.download(e) } }) { Label("Download", systemImage: "arrow.down.circle") }
            Button(action: { Task { await vm.markPlayed(e) } }) { Label("Mark Played", systemImage: "checkmark.circle") }
            if e.isDownloaded {
                Button(role: .destructive, action: { Task { await vm.deleteLocal(e) } }) { Label("Delete Local", systemImage: "trash") }
            }
        }
        .swipeActions(edge: .trailing) {
            if e.isDownloaded {
                Button(role: .destructive) { Task { await vm.deleteLocal(e) } } label: { Label("Delete", systemImage: "trash") }
            } else {
                Button { Task { await vm.download(e) } } label: { Label("Download", systemImage: "arrow.down.circle") }
            }
            Button { Task { await vm.markPlayed(e) } } label: { Label("Mark Played", systemImage: "checkmark.circle") }
        }
    }
}

#if DEBUG
struct LibraryView_Previews: PreviewProvider {
    static var previews: some View {
        LibraryView()
    }
}
#endif
