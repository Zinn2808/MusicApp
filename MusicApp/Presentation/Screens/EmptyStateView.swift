import SwiftUI

struct EmptyStateView: View {
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 8) {
            Text(title).font(.title2)
            Text(message).font(.caption).foregroundColor(.secondary)
        }
        .padding()
    }
}
