import SwiftUI

struct PlayerView: View {
    @StateObject var vm: PlayerViewModel

    init(viewModel: PlayerViewModel) {
        _vm = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ZStack {
            // background blur
            Color(.systemBackground).ignoresSafeArea()

            VStack(spacing: 20) {
                Spacer(minLength: 12)
                if let episode = vm.currentEpisode {
                    AsyncImage(url: episode.artworkURL) { phase in
                        switch phase {
                        case .empty: ProgressView().frame(maxWidth: .infinity)
                        case .success(let image): image.resizable().scaledToFit().cornerRadius(12).shadow(radius: 8)
                        case .failure: Image(systemName: "music.note").resizable().scaledToFit().cornerRadius(12)
                        @unknown default: EmptyView()
                        }
                    }
                    .frame(maxWidth: 360, maxHeight: 360)

                    VStack(spacing: 6) {
                        Text(episode.title).font(.title2).bold().multilineTextAlignment(.center)
                        Text(episode.podcastID).font(.caption).foregroundColor(.secondary)
                    }

                    // time slider
                    VStack {
                        Slider(value: Binding(get: { vm.playbackPosition }, set: { newVal in vm.playbackPosition = newVal }), in: 0...(vm.duration ?? max(1, vm.playbackPosition)), onEditingChanged: { editing in
                            if !editing { vm.seekTo(vm.playbackPosition) }
                        })
                        HStack {
                            Text(formatTime(vm.playbackPosition)).font(.caption2)
                            Spacer()
                            Text(formatTime(vm.duration ?? 0)).font(.caption2)
                        }
                    }
                    .padding(.horizontal)

                    // main controls
                    HStack(spacing: 40) {
                        Button(action: { vm.seek(by: -15) }) { Image(systemName: "gobackward.15") }
                        Button(action: { vm.togglePlayPause() }) { Image(systemName: vm.isPlaying ? "pause.circle.fill" : "play.circle.fill").font(.system(size: 64)) }
                        Button(action: { vm.seek(by: 30) }) { Image(systemName: "goforward.30") }
                    }
                    .foregroundColor(.primary)

                    // extras: speed + sleep + favorite + download
                    HStack(spacing: 24) {
                        Menu {
                            Button("0.5x") { vm.setRate(0.5) }
                            Button("1x") { vm.setRate(1) }
                            Button("1.25x") { vm.setRate(1.25) }
                            Button("1.5x") { vm.setRate(1.5) }
                            Button("2x") { vm.setRate(2) }
                        } label: {
                            Label("Speed", systemImage: "speedometer")
                        }

                        Button(action: { /* TODO: show sleep timer sheet */ }) {
                            Label("Sleep", systemImage: "moon.zzz")
                        }

                        Button(action: { vm.toggleCurrentFavorite() }) {
                            Image(systemName: vm.isCurrentFavorite ? "heart.fill" : "heart")
                                .foregroundColor(vm.isCurrentFavorite ? .red : .primary)
                        }

                        Button(action: { /* download action */ }) {
                            Image(systemName: episode.isDownloaded ? "checkmark.circle.fill" : "arrow.down.circle")
                        }
                    }
                    .font(.headline)
                    .padding(.top, 8)

                    Spacer()
                } else {
                    Text("No episode selected").foregroundColor(.secondary)
                    Spacer()
                }
            }
            .padding()
        }
    }

    func formatTime(_ t: TimeInterval) -> String {
        guard t.isFinite else { return "--:--" }
        let ti = Int(t)
        let s = ti % 60
        let m = (ti / 60) % 60
        let h = ti / 3600
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%02d:%02d", m, s)
    }
}

#if DEBUG
struct PlayerView_Previews: PreviewProvider {
    static var previews: some View {
        PlayerView(viewModel: PlayerViewModel.shared)
    }
}
#endif
