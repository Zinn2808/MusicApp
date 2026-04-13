import SwiftUI

struct MiniPlayerView: View {
    @StateObject var vm = PlayerViewModel.shared
    @State private var showFull = false

    var body: some View {
        if let episode = vm.currentEpisode {
            VStack {
                HStack {
                    VStack(alignment: .leading) {
                        Text(episode.title).lineLimit(1).font(.subheadline)
                        Text(episode.podcastID).lineLimit(1).font(.caption2)
                    }
                    Spacer()
                    Button(action: { vm.seek(by: -15) }) { Image(systemName: "gobackward.15") }
                    Button(action: { vm.togglePlayPause() }) { Image(systemName: vm.isPlaying ? "pause.fill" : "play.fill") }
                    Button(action: { vm.seek(by: 30) }) { Image(systemName: "goforward.30") }
                }
                .padding(.horizontal)
                .onTapGesture { showFull = true }
                .sheet(isPresented: $showFull) {
                    PlayerView(viewModel: vm)
                }
            }
            .padding(8)
            .background(.ultraThinMaterial)
        }
    }
}
