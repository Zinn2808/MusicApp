import Foundation

enum AppError: LocalizedError {
    case invalidURL
    case networkError(underlying: Error)
    case parseError
    case fileNotFound
    case persistenceError(underlying: Error)
    case playbackError(underlying: Error)
    case downloadError(underlying: Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "URL không hợp lệ"
        case .networkError(let e): return "Lỗi mạng: \(e.localizedDescription)"
        case .parseError: return "Không thể phân tích feed"
        case .fileNotFound: return "File không tìm thấy"
        case .persistenceError(let e): return "Lỗi lưu trữ: \(e.localizedDescription)"
        case .playbackError(let e): return "Lỗi phát: \(e.localizedDescription)"
        case .downloadError(let e): return "Lỗi tải xuống: \(e.localizedDescription)"
        }
    }
}
