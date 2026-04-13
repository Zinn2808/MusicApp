import Foundation

extension URL {
    func withHTTPS() -> URL {
        if scheme == "http" {
            var comps = URLComponents(url: self, resolvingAgainstBaseURL: false)
            comps?.scheme = "https"
            return comps?.url ?? self
        }
        return self
    }
}
