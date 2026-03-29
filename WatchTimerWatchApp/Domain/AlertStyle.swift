import Foundation

enum AlertStyle: String, CaseIterable, Identifiable, Codable {
    case light
    case urgent
    case extended

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .light:
            return "轻提醒"
        case .urgent:
            return "急促提醒"
        case .extended:
            return "较长提醒"
        }
    }
}
