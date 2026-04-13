import Foundation
import AVFoundation

final class AudioSessionManager {
    static let shared = AudioSessionManager()

    private init() {
        NotificationCenter.default.addObserver(self, selector: #selector(handleInterruption(_:)), name: AVAudioSession.interruptionNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleRouteChange(_:)), name: AVAudioSession.routeChangeNotification, object: nil)
    }

    func activateForPlayback() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .spokenAudio, options: [.allowBluetooth, .allowAirPlay])
            try session.setActive(true)
            print("[AudioSessionManager] Activated audio session for playback")
        } catch {
            print("[AudioSessionManager] Failed to activate audio session: \(error)")
        }
    }

    func deactivate() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setActive(false)
            print("[AudioSessionManager] Deactivated audio session")
        } catch {
            print("[AudioSessionManager] Failed to deactivate audio session: \(error)")
        }
    }

    @objc private func handleInterruption(_ n: Notification) {
        guard let info = n.userInfo,
              let raw = info[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
        switch type {
        case .began:
            NotificationCenter.default.post(name: .audioInterruptionBegan, object: nil)
            print("[AudioSessionManager] Interruption began")
        case .ended:
            if let optsRaw = info[AVAudioSessionInterruptionOptionKey] as? UInt {
                let opts = AVAudioSession.InterruptionOptions(rawValue: optsRaw)
                NotificationCenter.default.post(name: .audioInterruptionEnded, object: opts)
                print("[AudioSessionManager] Interruption ended; options=\(opts)")
            } else {
                NotificationCenter.default.post(name: .audioInterruptionEnded, object: nil)
            }
        @unknown default:
            break
        }
    }

    @objc private func handleRouteChange(_ n: Notification) {
        guard let info = n.userInfo,
              let reasonRaw = info[AVAudioSessionRouteChangeReasonKey] as? UInt,
              let reason = AVAudioSession.RouteChangeReason(rawValue:reasonRaw) else { return }
        switch reason {
        case .oldDeviceUnavailable:
            NotificationCenter.default.post(name: .audioRouteChangedOldDeviceUnavailable, object: nil)
            print("[AudioSessionManager] Route change: old device unavailable (probably unplug)")
        default:
            break
        }
    }
}

extension Notification.Name {
    static let audioInterruptionBegan = Notification.Name("AudioSessionManager.InterruptionBegan")
    static let audioInterruptionEnded = Notification.Name("AudioSessionManager.InterruptionEnded")
    static let audioRouteChangedOldDeviceUnavailable = Notification.Name("AudioSessionManager.RouteChangeOldDeviceUnavailable")
}
