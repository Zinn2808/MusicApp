import Foundation

struct DownloadTaskModel: Codable, Identifiable {
    let id: String
    let episodeID: String
    let url: URL
    var progress: Double = 0
    var resumeData: Data?
    var localFilePath: String? = nil
    var state: DownloadState = .pending
}

enum DownloadState: String, Codable {
    case pending
    case downloading
    case completed
    case failed
    case cancelled
}
