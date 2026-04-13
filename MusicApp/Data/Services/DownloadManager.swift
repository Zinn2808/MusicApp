import Foundation
import UIKit

final class DownloadManager: NSObject, URLSessionDownloadDelegate {
    static let shared = DownloadManager()

    private lazy var session: URLSession = {
        let cfg = URLSessionConfiguration.default
        return URLSession(configuration: cfg, delegate: self, delegateQueue: nil)
    }()

    private var tasks: [String: DownloadTaskModel] = [:]
    private var urlSessionTasks: [String: URLSessionDownloadTask] = [:] // map model.id -> task

    func download(url: URL, episodeID: String) async throws -> DownloadTaskModel {
        let id = UUID().uuidString
        let task = session.downloadTask(with: url)
        let model = DownloadTaskModel(id: id, episodeID: episodeID, url: url)
        var m = model
        m.state = .downloading
        tasks[id] = m
        urlSessionTasks[id] = task
        task.resume()
        return model
    }

    func cancelDownload(taskID: String) {
        if let t = urlSessionTasks[taskID] {
            t.cancel()
            urlSessionTasks[taskID] = nil
            tasks[taskID]?.state = .cancelled
            NotificationCenter.default.post(name: .downloadCancelled, object: tasks[taskID])
        }
    }

    func resumeDownload(taskID: String) async throws {
        // Not implemented for partial resume in this MVP; placeholder
        throw AppError.downloadError(underlying: NSError(domain: "DownloadManager", code: -1, userInfo: [NSLocalizedDescriptionKey: "Resume not implemented"]))
    }

    func localFileURL(for episodeID: String) -> URL? {
        // Prefer task-tracked local path
        for (_, model) in tasks where model.episodeID == episodeID {
            if let path = model.localFilePath {
                return URL(fileURLWithPath: path)
            }
        }
        // fallback: search application support for a file matching episodeID in stored episodes (best-effort)
        let base = FileManager.appSupportDirectory
        if let files = try? FileManager.default.contentsOfDirectory(at: base, includingPropertiesForKeys: nil)
        {
            for f in files {
                if f.lastPathComponent.contains(episodeID) || f.lastPathComponent.contains(episodeID.replacingOccurrences(of: "-", with: "")) {
                    return f
                }
            }
        }
        return nil
    }

    /// Delete local file for episode. If fileURL provided, try that first. Posts `.downloadDeleted` notification on success.
    func deleteLocalFile(episodeID: String, fileURL: URL?) async throws {
        // stop tracking any ongoing task pointing to this file
        if let provided = fileURL {
            if FileManager.default.fileExists(atPath: provided.path) {
                do {
                    try FileManager.default.removeItem(at: provided)
                    // update any models that referenced this path
                    for (key, var model) in tasks where model.episodeID == episodeID {
                        if model.localFilePath == provided.path {
                            model.localFilePath = nil
                            model.state = .pending
                            tasks[key] = model
                        }
                    }
                    NotificationCenter.default.post(name: Notification.Name("DownloadManager.Deleted"), object: ["episodeID": episodeID, "path": provided.path])
                    return
                } catch {
                    throw AppError.persistenceError(underlying: error)
                }
            }
        }
        // fallback: try to find in tracked tasks
        if let entry = tasks.first(where: { $0.value.episodeID == episodeID && $0.value.localFilePath != nil }) {
            let path = entry.value.localFilePath!
            if FileManager.default.fileExists(atPath: path) {
                do {
                    try FileManager.default.removeItem(atPath: path)
                    var m = entry.value
                    m.localFilePath = nil
                    m.state = .pending
                    tasks[entry.key] = m
                    NotificationCenter.default.post(name: Notification.Name("DownloadManager.Deleted"), object: ["episodeID": episodeID, "path": path])
                    return
                } catch {
                    throw AppError.persistenceError(underlying: error)
                }
            }
        }
        // final fallback: attempt to find any file in App Support that seems to match
        let fm = FileManager.default
        let urls = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)
        let base = urls.first ?? fm.temporaryDirectory
        if let files = try? FileManager.default.contentsOfDirectory(at: base, includingPropertiesForKeys: nil) {
            for f in files {
                if f.lastPathComponent.contains(episodeID) {
                    do {
                        try FileManager.default.removeItem(at: f)
                        NotificationCenter.default.post(name: Notification.Name("DownloadManager.Deleted"), object: ["episodeID": episodeID, "path": f.path])
                        return
                    } catch {
                        throw AppError.persistenceError(underlying: error)
                    }
                }
            }
        }
        // nothing found -> throw notFound
        throw AppError.fileNotFound
    }

    // URLSessionDownloadDelegate
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let srcURL = downloadTask.originalRequest?.url else { return }
        // find model by matching original URL
        guard let modelEntry = tasks.first(where: { $0.value.url == srcURL }) else { return }
        let modelID = modelEntry.key
        let fm = FileManager.default
        let destDir = FileManager.appSupportDirectory.appendingPathComponent(Bundle.main.bundleIdentifier ?? "MusicApp")
        try? fm.createDirectory(at: destDir, withIntermediateDirectories: true)
        let dest = destDir.appendingPathComponent(srcURL.lastPathComponent)
        do {
            if fm.fileExists(atPath: dest.path) {
                try fm.removeItem(at: dest)
            }
            try fm.moveItem(at: location, to: dest)
            tasks[modelID]?.localFilePath = dest.path
            tasks[modelID]?.state = .completed
            // persist mapping into repository so episodes know they have local files
            Task {
                await PodcastRepository.shared.setLocalPath(forEpisodeID: tasks[modelID]!.episodeID, localPath: dest.path)
            }
            // notify
            NotificationCenter.default.post(name: .downloadCompleted, object: tasks[modelID])
            print("[DownloadManager] Downloaded \(srcURL) -> \(dest.path)")
            // Persist info -- here we could update PodcastRepository mapping; post notification for listeners
        } catch {
            tasks[modelID]?.state = .failed
            print("[DownloadManager] Failed to move downloaded file: \(error)")
            NotificationCenter.default.post(name: .downloadFailed, object: tasks[modelID])
        }
        urlSessionTasks[modelID] = nil
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard let srcURL = downloadTask.originalRequest?.url,
              let modelEntry = tasks.first(where: { $0.value.url == srcURL }) else { return }
        let modelID = modelEntry.key
        let progress = Double(totalBytesWritten) / Double(max(1, totalBytesExpectedToWrite))
        tasks[modelID]?.progress = progress
        NotificationCenter.default.post(name: .downloadProgressUpdated, object: tasks[modelID])
    }
}

extension Notification.Name {
    static let downloadCompleted = Notification.Name("DownloadManager.Completed")
    static let downloadFailed = Notification.Name("DownloadManager.Failed")
    static let downloadProgressUpdated = Notification.Name("DownloadManager.Progress")
    static let downloadCancelled = Notification.Name("DownloadManager.Cancelled")
    // Note: .downloadDeleted is intentionally not declared as a static here to avoid main-actor isolation issues in some build settings.
}
