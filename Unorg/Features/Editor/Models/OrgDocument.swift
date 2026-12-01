import Foundation

struct OrgDocument: Hashable {
    var blocks: [OrgBlock]

    var todoItems: [OrgTodoItem] {
        var ancestors: [(level: Int, title: String)] = []
        var items: [OrgTodoItem] = []

        for block in blocks where block.kind == .heading {
            ancestors.removeAll { $0.level >= block.level }

            if let keyword = block.todo, let orgID = block.orgID {
                items.append(OrgTodoItem(
                    id: orgID,
                    blockID: block.id,
                    title: block.text,
                    keyword: keyword,
                    level: block.level,
                    tags: block.tags,
                    scheduled: block.scheduled,
                    deadline: block.deadline,
                    closed: block.closed,
                    outlinePath: ancestors.map(\.title)
                ))
            }
            ancestors.append((block.level, block.text))
        }
        return items
    }

    func plainTextPreview(maxLength: Int) -> String {
        var preview = ""
        for block in blocks {
            let text: String = switch block.kind {
            case .heading, .paragraph: OrgTimestamp.replacingTimestamps(in: block.text)
            case .table: (block.table?.rows ?? []).joined().filter { !$0.isEmpty }.joined(separator: " ")
            }
            let trimmed = text.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }
            preview += preview.isEmpty ? trimmed : " " + trimmed
            if preview.count >= maxLength { break }
        }
        return String(preview.prefix(maxLength))
    }

    @discardableResult
    mutating func assignMissingTodoIDs() -> Bool {
        var changed = false
        for index in blocks.indices where blocks[index].isTodo && blocks[index].orgID == nil {
            blocks[index].orgID = UUID().uuidString
            changed = true
        }
        return changed
    }
}
