import SwiftUI

struct FloatingMiniPlayerView: View {
    @StateObject private var vm = PlayerViewModel.shared
    @State private var offset: CGSize = .zero
    @SceneStorage("floatingMiniX") private var storedX: Double = 20
    @SceneStorage("floatingMiniY") private var storedY: Double = 200
    @State private var showFull = false

    var body: some View {
        GeometryReader { geo in
            if let episode = vm.currentEpisode, vm.floatingVisible {
                HStack(spacing: 12) {
                    // Artwork
                    AsyncImage(url: episode.artworkURL) { phase in
                        switch phase {
                        case .empty:
                            Circle().fill(Color.gray.opacity(0.2)).frame(width:56, height:56)
                        case .success(let img):
                            img.resizable().scaledToFill().frame(width:56, height:56).clipShape(Circle())
                        case .failure:
                            Circle().fill(Color.gray.opacity(0.12)).frame(width:56, height:56).overlay(Image(systemName: "music.note").foregroundColor(.secondary))
                        @unknown default: EmptyView()
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(episode.title).font(.footnote).fontWeight(.semibold).lineLimit(1)
                        Text(episode.podcastID).font(.caption2).foregroundColor(.secondary).lineLimit(1)
                        // small progress
                        ProgressView(value: (episode.duration ?? 0) > 0 ? min(1.0, (episode.playedPosition / (episode.duration ?? 1.0))) : 0)
                            .progressViewStyle(.linear)
                            .tint(.accentColor)
                            .frame(height: 3)
                            .cornerRadius(2)
                    }

                    Spacer()

                    HStack(spacing: 10) {
                        Button(action: { vm.seek(by: -15) }) { Image(systemName: "gobackward.15") }
                        Button(action: { vm.togglePlayPause() }) { Image(systemName: vm.isPlaying ? "pause.circle.fill" : "play.circle.fill").font(.title2) }
                        Button(action: { vm.seek(by: 30) }) { Image(systemName: "goforward.30") }
                    }

                    Button(action: { vm.closeFloating() }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                }
                .padding(10)
                .background(.regularMaterial)
                .cornerRadius(14)
                .shadow(color: Color.black.opacity(0.12), radius: 8, x: 0, y: 4)
                .frame(maxWidth: 360)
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
                            let clampedX = min(max(8, finalX), Double(geo.size.width - 8 - 360))
                            let clampedY = min(max(44, finalY), Double(geo.size.height - 80))
                            storedX = clampedX
                            storedY = clampedY
                            offset = .zero
                        }
                )
                .sheet(isPresented: $showFull) {
                    PlayerView(viewModel: vm)
                }
                .animation(.spring(), value: offset)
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
