import SwiftUI

extension OrgTodoKeyword {
    var tint: Color {
        switch self {
        case .todo: .secondary
        case .next: .blue
        case .waiting: .orange
        case .done: .accentColor
        case .cancelled: .gray
        }
    }
}
