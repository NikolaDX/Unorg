import SwiftUI

extension AgendaEntry {
    var tint: Color {
        if isOverdue { return .red }
        switch kind {
        case .scheduled: return .accentColor
        case .deadline: return .orange
        }
    }
}
