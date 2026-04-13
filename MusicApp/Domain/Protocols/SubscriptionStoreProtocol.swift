import Foundation

protocol SubscriptionStoreProtocol {
    func loadSubscriptions() -> [Podcast]
    func saveSubscriptions(_ podcasts: [Podcast])
}
