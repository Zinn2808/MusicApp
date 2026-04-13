import Foundation

final class LocalStore: SubscriptionStoreProtocol {
    static let shared = LocalStore()
    private let key = "subscriptions"

    func loadSubscriptions() -> [Podcast] {
        guard let data = UserDefaults.standard.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([Podcast].self, from: data)) ?? []
    }

    func saveSubscriptions(_ podcasts: [Podcast]) {
        if let data = try? JSONEncoder().encode(podcasts) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
