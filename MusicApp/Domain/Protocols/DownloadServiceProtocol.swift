import Foundation

protocol DownloadServiceProtocol: AnyObject {
    func download(url: URL, episodeID: String) async throws -> DownloadTaskModel
    func cancelDownload(taskID: String)
    func resumeDownload(taskID: String) async throws
    func localFileURL(for episodeID: String) -> URL?
}
