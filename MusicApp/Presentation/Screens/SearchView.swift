import SwiftUI

struct SearchView: View {
    @StateObject var vm = SearchViewModel()
    @State private var urlText: String = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                TextField("Enter RSS feed URL", text: $urlText)
                    .textFieldStyle(.roundedBorder)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                Button("Preview & Subscribe") {
                    Task { await vm.preview(urlString: urlText) }
                }
                if let loading = vm.isLoading, loading {
                    ProgressView()
                }
                if let error = vm.errorMessage {
                    Text(error).foregroundColor(.red)
                }
                if let podcast = vm.previewPodcast {
                    VStack(alignment: .leading) {
                        Text(podcast.title).font(.headline)
                        Text(podcast.author ?? "").font(.caption)
                        Button("Subscribe") {
                            Task { await vm.subscribePreview() }
                        }
                    }
                    .padding()
                    .background(.thinMaterial)
                    .cornerRadius(8)
                }

                // Debug helpers
                HStack {
                    Button("Debug: Print store file") {
                        PodcastRepository.shared.debugPrintStore()
                    }
                    Button("Debug: Print base dir") {
                        print("AppSupport dir: \(FileManager.appSupportDirectory.path)")
                        print("Repo base: \(PodcastRepository.shared.debugBaseDirectoryPath())")
                    }
                }

                Spacer()
            }
            .padding()
            .navigationTitle("Add Feed")
        }
    }
}
