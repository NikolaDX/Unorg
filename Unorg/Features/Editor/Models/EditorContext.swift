import Foundation

enum EditorContext: Equatable {
    case none
    case paragraph(isInDate: Bool)
    case heading(level: Int)
    case todo(OrgTodoKeyword)
    case table
}

struct TableCell: Hashable {
    let row: Int
    let column: Int
}

struct EditorFocusRequest: Equatable {
    let blockID: UUID
    let offset: Int
    let token = UUID()
}

struct TableFocusRequest: Equatable {
    let blockID: UUID
    let cell: TableCell
    let token = UUID()
}
