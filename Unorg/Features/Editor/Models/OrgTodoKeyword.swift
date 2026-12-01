import Foundation

enum OrgTodoKeyword: String, CaseIterable, Identifiable, Hashable {
    case todo = "TODO"
    case next = "NEXT"
    case waiting = "WAITING"
    case done = "DONE"
    case cancelled = "CANCELLED"

    var id: String { rawValue }

    var isDone: Bool {
        self == .done || self == .cancelled
    }

    var title: LocalizedStringResource {
        switch self {
        case .todo: "To Do"
        case .next: "Next"
        case .waiting: "Waiting"
        case .done: "Done"
        case .cancelled: "Cancelled"
        }
    }

    var systemImage: String {
        switch self {
        case .todo: "circle"
        case .next: "arrow.right.circle"
        case .waiting: "pause.circle"
        case .done: "checkmark.circle.fill"
        case .cancelled: "xmark.circle.fill"
        }
    }
}
