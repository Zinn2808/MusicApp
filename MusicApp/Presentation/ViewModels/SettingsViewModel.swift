import Foundation
import Combine

@MainActor
class SettingsViewModel: ObservableObject {
    @Published var downloadOnWiFiOnly: Bool = true
    @Published var autoDelete: Bool = false

    func clearCache() {
        // TODO: remove Application Support cached files
    }
}
