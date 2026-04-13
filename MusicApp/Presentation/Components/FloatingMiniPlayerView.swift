import SwiftUI

struct FloatingMiniPlayerView: View {
    @StateObject private var vm = PlayerViewModel.shared
    @State private var offset: CGSize = .zero
    @SceneStorage("floatingMiniX") private var storedX: Double = 20
    @SceneStorage("floatingMiniY") private var storedY: Double = 200
    @State private var showFull = false

    var body: some View {
        GeometryReader { geo in
            if let episode = vm.currentEpisode {
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        AsyncImage(url: episode.artworkURL) { phase in
                            switch phase {
                            case .empty: ProgressView().frame(width: 44, height: 44)
                            case .success(let image): image.resizable().scaledToFill().frame(width:44, height:44).cornerRadius(6).clipped()
                            case .failure: Image(systemName: "music.note").frame(width:44, height:44)
                            @unknown default: EmptyView()
                            }
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(episode.title).font(.caption2).lineLimit(1)
                            Text(episode.podcastID).font(.caption2).foregroundColor(.secondary).lineLimit(1)
                        }
                        Spacer()
                        Button(action: { vm.seek(by: -15) }) { Image(systemName: "gobackward.15") }
                        Button(action: { vm.togglePlayPause() }) { Image(systemName: vm.isPlaying ? "pause.fill" : "play.fill") }
                        Button(action: { vm.seek(by: 30) }) { Image(systemName: "goforward.30") }
                    }
                    .padding(8)
                }
                .background(.ultraThinMaterial)
                .cornerRadius(12)
                .shadow(radius: 6)
                .frame(maxWidth: 340)
                .onTapGesture { showFull = true }
                .offset(x: offset.width + CGFloat(storedX), y: offset.height + CGFloat(storedY))
                .gesture(
                    DragGesture(minimumDistance: 5)
                        .onChanged { g in
                            offset = g.translation
                        }
                        .onEnded { g in
                            let finalX = Double(CGFloat(storedX) + g.translation.width)
                            let finalY = Double(CGFloat(storedY) + g.translation.height)
                            // clamp into safe area
                            let clampedX = min(max(8, finalX), Double(geo.size.width - 8 - 340))
                            let clampedY = min(max(44, finalY), Double(geo.size.height - 80))
                            storedX = clampedX
                            storedY = clampedY
                            offset = .zero
                        }
                )
                .sheet(isPresented: $showFull) {
                    PlayerView(viewModel: vm)
                }
                .animation(.interactiveSpring(), value: offset)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .ignoresSafeArea(edges: .all)
    }
}

#if DEBUG
struct FloatingMiniPlayerView_Previews: PreviewProvider {
    static var previews: some View {
        FloatingMiniPlayerView()
    }
}
#endif
