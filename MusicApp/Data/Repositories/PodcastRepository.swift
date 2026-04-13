import Foundation

final class PodcastRepository: PodcastRepositoryProtocol {
    static let shared = PodcastRepository()

    // Store under Application Support/<bundle-id>/ to avoid writing to global Application Support
    private var baseDirectory: URL {
        let bundleID = Bundle.main.bundleIdentifier ?? "MusicApp"
        return FileManager.appSupportDirectory.appendingPathComponent(bundleID, isDirectory: true)
    }

    private var storeURL: URL { baseDirectory.appendingPathComponent("podcasts.json") }
    private var episodesURL: URL { baseDirectory.appendingPathComponent("episodes.json") }

    private var podcasts: [Podcast] = []
    private var episodesStore: [String: [Episode]] = [:] // key: podcast.feedURL.absoluteString
    private let queue = DispatchQueue(label: "PodcastRepository.queue", attributes: .concurrent)

    init() {
        loadFromDisk()
    }

    func fetchSubscribedPodcasts() async throws -> [Podcast] {
        return try await withCheckedThrowingContinuation { (cont: CheckedContinuation<[Podcast], Error>) in
            queue.async {
                cont.resume(returning: self.podcasts)
            }
        }
    }

    func subscribe(_ podcast: Podcast) async throws {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            queue.async(flags: .barrier) {
                if !self.podcasts.contains(podcast) {
                    self.podcasts.append(podcast)
                    do {
                        try self.saveToDisk()
                        // debug
                        print("[PodcastRepository] Subscribed podcast: \(podcast.title), total subscriptions: \(self.podcasts.count)")
                        print("[PodcastRepository] storeURL=\(self.storeURL.path), fileExists=\(FileManager.default.fileExists(atPath: self.storeURL.path))")
                    } catch {
                        print("PodcastRepository: failed saving podcasts: \(error)")
                        cont.resume(throwing: error)
                        return
                    }
                    // notify listeners that podcasts changed
                    NotificationCenter.default.post(name: .podcastsUpdated, object: nil)
                } else {
                    print("[PodcastRepository] Podcast already subscribed: \(podcast.title)")
                }
                cont.resume(returning: ())
            }
        }
    }

    func unsubscribe(_ podcast: Podcast) async throws {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            queue.async(flags: .barrier) {
                self.podcasts.removeAll { $0.feedURL == podcast.feedURL }
                self.episodesStore[podcast.feedURL.absoluteString] = nil
                do { try self.saveToDisk() } catch { print("PodcastRepository: failed saving podcasts after unsubscribe: \(error)"); cont.resume(throwing: error); return }
                // notify listeners that podcasts changed
                NotificationCenter.default.post(name: .podcastsUpdated, object: nil)
                cont.resume(returning: ())
            }
        }
    }

    func saveEpisode(_ episode: Episode) async throws {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            queue.async(flags: .barrier) {
                var list = self.episodesStore[episode.podcastID] ?? []
                if let idx = list.firstIndex(where: { $0.id == episode.id }) {
                    // replace existing episode
                    list[idx] = episode
                } else {
                    list.append(episode)
                }
                self.episodesStore[episode.podcastID] = list
                do { try self.saveEpisodesToDisk() } catch { print("PodcastRepository: failed saving episodes: \(error)"); cont.resume(throwing: error); return }
                cont.resume(returning: ())
            }
        }
    }

    func fetchEpisodes(for podcast: Podcast) async throws -> [Episode] {
        return try await withCheckedThrowingContinuation { (cont: CheckedContinuation<[Episode], Error>) in
            queue.async {
                if let list = self.episodesStore[podcast.feedURL.absoluteString], !list.isEmpty {
                    cont.resume(returning: list)
                    return
                }
                // fetch from network
                Task {
                    do {
                        let parser = RSSFeedParser()
                        let (_, episodes) = try await parser.parseFeed(from: podcast.feedURL)
                        self.queue.async(flags: .barrier) {
                            self.episodesStore[podcast.feedURL.absoluteString] = episodes
                            do { try self.saveEpisodesToDisk() } catch {
                                print("PodcastRepository: failed saving episodes after fetch: \(error)")
                            }
                        }
                        cont.resume(returning: episodes)
                    } catch {
                        cont.resume(throwing: error)
                    }
                }
            }
        }
    }

    func setLocalPath(forEpisodeID episodeID: String, localPath: String) async {
        // find the episode in episodesStore and update its localFileURL & isDownloaded
        await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
            queue.async(flags: .barrier) {
                var changed = false
                for (key, var list) in self.episodesStore {
                    if let idx = list.firstIndex(where: { $0.id == episodeID }) {
                        var ep = list[idx]
                        ep.isDownloaded = true
                        ep.localFileURL = URL(fileURLWithPath: localPath)
                        list[idx] = ep
                        self.episodesStore[key] = list
                        changed = true
                        break
                    }
                }
                if changed {
                    do { try self.saveEpisodesToDisk() } catch { print("PodcastRepository: failed saving episodes after setLocalPath: \(error)") }
                    NotificationCenter.default.post(name: .episodesUpdated, object: nil)
                }
                cont.resume(returning: ())
            }
        }
    }

    /// Return local file URL if any for the given episode id
    func localFileURL(forEpisodeID episodeID: String) async -> URL? {
        return await withCheckedContinuation { (cont: CheckedContinuation<URL?, Never>) in
            queue.async {
                for (_, list) in self.episodesStore {
                    if let ep = list.first(where: { $0.id == episodeID }), let url = ep.localFileURL {
                        cont.resume(returning: url)
                        return
                    }
                }
                cont.resume(returning: nil)
            }
        }
    }

    // MARK: - Persistence
    private func loadFromDisk() {
        do {
            try FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
            print("[PodcastRepository] baseDirectory=\(baseDirectory.path)")
            print("[PodcastRepository] storeURL=\(storeURL.path)")
            print("[PodcastRepository] episodesURL=\(episodesURL.path)")
            print("[PodcastRepository] store file exists: \(FileManager.default.fileExists(atPath: storeURL.path))")
            if FileManager.default.fileExists(atPath: storeURL.path) {
                let data = try Data(contentsOf: storeURL)
                if let s = String(data: data, encoding: .utf8) {
                    print("[PodcastRepository] store file contents: \n\(s)")
                }
                let decoded = try JSONDecoder().decode([Podcast].self, from: data)
                podcasts = decoded
                print("[PodcastRepository] Loaded \(podcasts.count) podcasts from disk")
            } else {
                podcasts = []
                print("[PodcastRepository] No store file present; starting with empty podcasts list")
            }
        } catch {
            // no file yet or decode failed -> start empty
            podcasts = []
            print("[PodcastRepository] loadFromDisk: no data or failed to decode (\(error)). Starting empty.")
        }
        // load episodes
        do {
            if FileManager.default.fileExists(atPath: episodesURL.path) {
                let data = try Data(contentsOf: episodesURL)
                let decoded = try JSONDecoder().decode([String: [Episode]].self, from: data)
                episodesStore = decoded
                print("[PodcastRepository] Loaded episodes store with \(episodesStore.count) keys")
            } else {
                episodesStore = [:]
                print("[PodcastRepository] No episodes file present; starting empty episodes store")
            }
        } catch {
            episodesStore = [:]
            print("[PodcastRepository] loadFromDisk: no episodes data or failed to decode (\(error)).")
        }
    }

    private func saveToDisk() throws {
        // ensure directory exists
        try FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(podcasts)
        try data.write(to: storeURL, options: .atomic)
        print("[PodcastRepository] saveToDisk: Wrote \(podcasts.count) podcasts to \(storeURL.path)")
        // debug: read back and print
        do {
            let written = try Data(contentsOf: storeURL)
            if let s = String(data: written, encoding: .utf8) {
                print("[PodcastRepository] Written store content: \n\(s)")
            }
            if let attrs = try? FileManager.default.attributesOfItem(atPath: storeURL.path) {
                print("[PodcastRepository] store file attributes: \(attrs)")
            }
        } catch {
            print("[PodcastRepository] saveToDisk: unable to read back file after write: \(error)")
        }
    }

    private func saveEpisodesToDisk() throws {
        try FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(episodesStore)
        try data.write(to: episodesURL, options: .atomic)
        print("[PodcastRepository] saveEpisodesToDisk: Wrote \(episodesStore.count) keys to \(episodesURL.path)")
    }

    // Debug helpers used from UI for quick checks
    func debugPrintStore() {
        print("[PodcastRepository] Debug print storeURL=\(storeURL.path)")
        if FileManager.default.fileExists(atPath: storeURL.path) {
            if let data = try? Data(contentsOf: storeURL), let s = String(data: data, encoding: .utf8) {
                print("[PodcastRepository] store contents: \n\(s)")
            } else {
                print("[PodcastRepository] store exists but cannot read contents")
            }
        } else {
            print("[PodcastRepository] store file does not exist")
        }
    }

    func debugBaseDirectoryPath() -> String {
        return baseDirectory.path
    }
}

// Notification helper used by view models to observe repository changes
extension Notification.Name {
    static let podcastsUpdated = Notification.Name("PodcastRepository.PodcastsUpdated")
    static let episodesUpdated = Notification.Name("PodcastRepository.EpisodesUpdated")
}

// Validate stored podcasts by attempting to parse their feed. Remove those that fail parsing.
extension PodcastRepository {
    func removeInvalidSubscriptions() async -> [String] {
        var removed: [String] = []
        // make a local snapshot
        let current = await withCheckedContinuation { (cont: CheckedContinuation<[Podcast], Never>) in
            queue.async { cont.resume(returning: self.podcasts) }
        }
        for p in current {
            do {
                // try parsing feed; if parse fails it will throw
                let parser = RSSFeedParser()
                _ = try await parser.parseFeed(from: p.feedURL)
            } catch {
                // remove this podcast
                await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
                    queue.async(flags: .barrier) {
                        self.podcasts.removeAll { $0.feedURL == p.feedURL }
                        // also remove episodes
                        self.episodesStore[p.feedURL.absoluteString] = nil
                        do {
                            try self.saveToDisk()
                        } catch {
                            print("[PodcastRepository] removeInvalidSubscriptions: failed saving after removal: \(error)")
                        }
                        cont.resume(returning: ())
                    }
                }
                removed.append(p.title)
                print("[PodcastRepository] Removed invalid subscription: \(p.title) (\(p.feedURL))")
            }
        }
        if !removed.isEmpty {
            NotificationCenter.default.post(name: .podcastsUpdated, object: nil)
        }
        return removed
    }
}
