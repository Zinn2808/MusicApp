import Foundation
import MediaPlayer

final class RemoteCommandCenterManager {
    static let shared = RemoteCommandCenterManager()

    private init() {}

    func setupCommands(playHandler: @escaping ()->Void, pauseHandler: @escaping ()->Void, nextHandler: @escaping ()->Void, prevHandler: @escaping ()->Void, seekHandler: @escaping (MPRemoteCommandEvent)->MPRemoteCommandHandlerStatus) {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.isEnabled = true
        center.playCommand.addTarget { _ in playHandler(); return .success }
        center.pauseCommand.isEnabled = true
        center.pauseCommand.addTarget { _ in pauseHandler(); return .success }
        center.nextTrackCommand.isEnabled = true
        center.nextTrackCommand.addTarget { _ in nextHandler(); return .success }
        center.previousTrackCommand.isEnabled = true
        center.previousTrackCommand.addTarget { _ in prevHandler(); return .success }

        // skip forward/backward
        center.skipForwardCommand.preferredIntervals = [15]
        center.skipForwardCommand.isEnabled = true
        center.skipForwardCommand.addTarget { event in
            _ = seekHandler(event)
            return .success
        }
        center.skipBackwardCommand.preferredIntervals = [15]
        center.skipBackwardCommand.isEnabled = true
        center.skipBackwardCommand.addTarget { event in
            _ = seekHandler(event)
            return .success
        }
    }

    func removeTargets() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.removeTarget(nil)
        center.pauseCommand.removeTarget(nil)
        center.nextTrackCommand.removeTarget(nil)
        center.previousTrackCommand.removeTarget(nil)
        center.skipForwardCommand.removeTarget(nil)
        center.skipBackwardCommand.removeTarget(nil)
    }
}
