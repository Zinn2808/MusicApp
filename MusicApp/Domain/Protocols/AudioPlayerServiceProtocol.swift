import Foundation
import AVFoundation

protocol AudioPlayerServiceProtocol: AnyObject {
    var isPlaying: Bool { get }
    var currentTime: TimeInterval { get }
    var duration: TimeInterval? { get }

    func play(url: URL)
    func playLocal(url: URL)
    func pause()
    func seek(to time: TimeInterval)
    func togglePlayPause()
}
