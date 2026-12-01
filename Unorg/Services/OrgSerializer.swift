import Foundation

struct OrgSerializer {
    func serialize(_ document: OrgDocument) -> String {
        document.blocks.map(serialize).joined(separator: "\n") + "\n"
    }

    private func serialize(_ block: OrgBlock) -> String {
        switch block.kind {
        case .paragraph: block.text
        case .heading: serializeHeading(block)
        case .table: serializeTable(block.table ?? OrgTable())
        }
    }

    private func serializeHeading(_ block: OrgBlock) -> String {
        var headline = String(repeating: "*", count: max(block.level, 1))
        if let todo = block.todo {
            headline += " " + todo.rawValue
        }
        if !block.text.isEmpty {
            headline += " " + block.text
        }
        if !block.tags.isEmpty {
            headline += " :" + block.tags.joined(separator: ":") + ":"
        }

        var lines = [headline]

        let planning = [
            block.closed.map { "CLOSED: \($0.orgString)" },
            block.deadline.map { "DEADLINE: \($0.orgString)" },
            block.scheduled.map { "SCHEDULED: \($0.orgString)" },
        ].compactMap(\.self)
        if !planning.isEmpty {
            lines.append(planning.joined(separator: " "))
        }

        if !block.properties.isEmpty {
            lines.append(":PROPERTIES:")
            lines += block.properties.map { ":\($0.key): \($0.value)" }
            lines.append(":END:")
        }
        return lines.joined(separator: "\n")
    }

    private func serializeTable(_ table: OrgTable) -> String {
        let widths = (0..<table.columnCount).map { column in
            max(table.rows.map { $0.indices.contains(column) ? $0[column].count : 0 }.max() ?? 0, 1)
        }

        var lines = table.rows.map { row in
            let cells = widths.indices.map { column in
                let value = row.indices.contains(column) ? row[column] : ""
                return " " + value.padding(toLength: widths[column], withPad: " ", startingAt: 0) + " "
            }
            return "|" + cells.joined(separator: "|") + "|"
        }

        if table.hasHeader, table.rows.count > 1 {
            let separator = "|" + widths.map { String(repeating: "-", count: $0 + 2) }.joined(separator: "+") + "|"
            lines.insert(separator, at: 1)
        }
        return lines.joined(separator: "\n")
    }
}
