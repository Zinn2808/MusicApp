import SwiftUI

struct EpisodeRowView: View {
    let episode: Episode
    var onPlay: (() -> Void)?
    var onDownload: (() -> Void)?
    var onDeleteLocal: (() -> Void)?

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(episode.title).font(.headline)
                Text(episode.publishedDate?.description ?? "").font(.caption)
            }
            Spacer()
            VStack(alignment: .trailing) {
                Text(episode.formattedDuration).font(.caption)
                HStack(spacing: 8) {
                    Button(action: { onPlay?() }) { Image(systemName: "play.fill") }
                    if episode.isDownloaded {
                        Button(action: { onDeleteLocal?() }) { Image(systemName: "trash") }
                    } else {
                        Button(action: { onDownload?() }) { Image(systemName: "arrow.down.to.line") }
                    }
                }
            }
        }
    }
}
