// small helper to expose shared PlayerViewModel to UI
import Foundation
import Combine

extension PlayerViewModel {
    static var sharedInstance: PlayerViewModel { shared }
}
