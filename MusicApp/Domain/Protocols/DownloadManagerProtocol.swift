import Foundation

protocol DownloadManagerProtocol: AnyObject {
    func downloadEpisode(url: URL, episodeID: String) async throws
    func cancel(episodeID: String)
}
