import SwiftUI

struct LibraryView: View {
    @StateObject var vm = LibraryViewModel()

    var body: some View {
        NavigationStack {
            List {
                ForEach(vm.episodes) { e in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(e.title).font(.headline)
                            Text(e.podcastID).font(.caption)
                        }
                        Spacer()
                        if e.isDownloaded { Image(systemName: "arrow.down.circle.fill") }
                    }
                }
            }
            .navigationTitle("Library")
            .task { await vm.loadLibrary() }
        }
    }
}
