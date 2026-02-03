import SwiftUI

enum ClipboardCategory: String, Codable, CaseIterable {
    case text
    case image
    case link
    case email
    case color
    case json
    case sql
    case code
    case command

    var icon: String {
        switch self {
        case .text: return "text.alignleft"
        case .image: return "photo"
        case .link: return "link"
        case .email: return "envelope"
        case .color: return "paintpalette"
        case .json: return "curlybraces"
        case .sql: return "tablecells"
        case .code: return "chevron.left.slash.chevron.right"
        case .command: return "terminal"
        }
    }

    var color: Color {
        switch self {
        case .text: return .gray
        case .image: return .blue
        case .link: return .cyan
        case .email: return .orange
        case .color: return .pink
        case .json: return .purple
        case .sql: return .green
        case .code: return .indigo
        case .command: return .mint
        }
    }
}
