import Foundation

struct SubscriptionSettings: Codable {
    var autoDownload: Bool = false
    var downloadOnCellular: Bool = false
    var keepDownloadedEpisodes: Bool = true
}
