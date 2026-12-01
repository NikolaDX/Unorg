import Foundation

struct OrgTodoItem: Identifiable, Hashable {
    let id: String
    let blockID: UUID
    let title: String
    let keyword: OrgTodoKeyword
    let level: Int
    let tags: [String]
    let scheduled: OrgTimestamp?
    let deadline: OrgTimestamp?
    let closed: OrgTimestamp?
    let outlinePath: [String]
}
