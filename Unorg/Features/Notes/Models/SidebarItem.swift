import Foundation

enum SidebarItem: Hashable {
    case note(DailyNote.ID)
    case section(noteID: DailyNote.ID, headingIndex: Int?)

    var noteID: DailyNote.ID {
        switch self {
        case .note(let id): id
        case .section(let id, _): id
        }
    }

    var headingIndex: Int? {
        if case .section(_, let headingIndex) = self {
            return headingIndex
        }
        return nil
    }
}

struct TagToken: Identifiable, Hashable {
    let name: String
    var id: String { name }
}
