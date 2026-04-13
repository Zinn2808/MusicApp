import SwiftUI

struct PlayerView: View {
    @StateObject var vm: PlayerViewModel

    init(viewModel: PlayerViewModel) {
        _vm = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        VStack(spacing: 16) {
            if let episode = vm.currentEpisode {
                AsyncImage(url: episode.artworkURL) { phase in
                    switch phase {
                    case .empty: ProgressView()
                    case .success(let image): image.resizable().scaledToFit().cornerRadius(8)
                    case .failure: Image(systemName: "music.note")
                    @unknown default: EmptyView()
                    }
                }
                Text(episode.title).font(.title2)
                Text(episode.podcastID).font(.caption)

                // progress slider with current time / duration
                VStack {
                    Slider(value: Binding(get: {
                        vm.playbackPosition
                    }, set: { newVal in
                        vm.playbackPosition = newVal
                    }), in: 0...(vm.duration ?? max(1, vm.playbackPosition)), onEditingChanged: { editing in
                        if !editing {
                            vm.seekTo(vm.playbackPosition)
                        }
                    }) {
                        Text("position")
                    }
                    HStack {
                        Text(formatTime(vm.playbackPosition)).font(.caption)
                        Spacer()
                        Text(formatTime(vm.duration ?? 0)).font(.caption)
                    }
                }

                // playback controls
                HStack(spacing: 40) {
                    Button(action: { vm.seek(by: -15) }) { Image(systemName: "gobackward.15") }
                    Button(action: { vm.togglePlayPause() }) { Image(systemName: vm.isPlaying ? "pause.circle.fill" : "play.circle.fill") }
                    Button(action: { vm.seek(by: 30) }) { Image(systemName: "goforward.30") }
                }
                .font(.system(size: 44))

                // playback speed
                HStack {
                    Text("Speed:")
                    Picker("Speed", selection: Binding(get: { vm.playbackRate }, set: { vm.setRate($0) })) {
                        Text("0.5x").tag(Float(0.5))
                        Text("1x").tag(Float(1.0))
                        Text("1.25x").tag(Float(1.25))
                        Text("1.5x").tag(Float(1.5))
                        Text("2x").tag(Float(2.0))
                    }
                    .pickerStyle(.segmented)
                }

                Spacer()
            } else {
                Text("No episode")
            }
        }
        .padding()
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
