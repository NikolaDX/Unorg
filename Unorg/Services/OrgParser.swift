import Foundation

struct OrgParser {
    private let headingPattern = /^(\*+)(?:[ \t]+(.*))?$/
    private let tagsPattern = /^(.*?)[ \t]+(:(?:[\w@#%]+:)+)[ \t]*$/
    private let planningPattern = /(SCHEDULED|DEADLINE|CLOSED):[ \t]*([<\[][^>\]]*[>\]])/
    private let propertyPattern = /^[ \t]*:([^:\s]+):[ \t]*(.*)$/
    private let tableSeparatorPattern = /^\|[-+:| \t]*$/

    func parse(_ source: String) -> OrgDocument {
        var lines = source
            .replacingOccurrences(of: "\r\n", with: "\n")
            .components(separatedBy: "\n")
        if lines.last == "" {
            lines.removeLast()
        }

        var blocks: [OrgBlock] = []
        var index = 0
        while index < lines.count {
            let line = lines[index]

            if var heading = parseHeading(line) {
                index += 1
                if index < lines.count, parsePlanning(lines[index], into: &heading) {
                    index += 1
                }
                if index < lines.count, let (properties, end) = parseProperties(lines, from: index) {
                    heading.properties = properties
                    index = end + 1
                }
                blocks.append(heading)
            } else if isTableLine(line) {
                var tableLines: [String] = []
                while index < lines.count, isTableLine(lines[index]) {
                    tableLines.append(lines[index])
                    index += 1
                }
                blocks.append(.table(parseTable(tableLines)))
            } else {
                blocks.append(.paragraph(line))
                index += 1
            }
        }

        return OrgDocument(blocks: blocks.isEmpty ? [.paragraph()] : blocks)
    }

    // MARK: - Headings

    private func parseHeading(_ line: String) -> OrgBlock? {
        guard let match = line.wholeMatch(of: headingPattern) else { return nil }
        var title = String(match.output.2 ?? "")
        var todo: OrgTodoKeyword?
        var tags: [String] = []

        let firstWord = title.prefix { !$0.isWhitespace }
        if let keyword = OrgTodoKeyword(rawValue: String(firstWord)) {
            todo = keyword
            title = String(title.dropFirst(firstWord.count)).trimmingCharacters(in: .whitespaces)
        }

        if let tagMatch = title.wholeMatch(of: tagsPattern) {
            tags = tagMatch.output.2.split(separator: ":").map(String.init)
            title = String(tagMatch.output.1)
        }

        return OrgBlock(
            kind: .heading,
            level: match.output.1.count,
            text: title.trimmingCharacters(in: .whitespaces),
            todo: todo,
            tags: tags
        )
    }

    private func parsePlanning(_ line: String, into block: inout OrgBlock) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard ["SCHEDULED:", "DEADLINE:", "CLOSED:"].contains(where: trimmed.hasPrefix) else { return false }

        for match in trimmed.matches(of: planningPattern) {
            let timestamp = OrgTimestamp(orgString: String(match.output.2))
            switch match.output.1 {
            case "SCHEDULED": block.scheduled = timestamp
            case "DEADLINE": block.deadline = timestamp
            default: block.closed = timestamp
            }
        }
        return true
    }

    private func parseProperties(_ lines: [String], from start: Int) -> ([OrgProperty], Int)? {
        guard lines[start].trimmingCharacters(in: .whitespaces).uppercased() == ":PROPERTIES:" else { return nil }

        var properties: [OrgProperty] = []
        var index = start + 1
        while index < lines.count {
            let trimmed = lines[index].trimmingCharacters(in: .whitespaces)
            if trimmed.uppercased() == ":END:" {
                return (properties, index)
            }
            if let match = trimmed.wholeMatch(of: propertyPattern) {
                properties.append(OrgProperty(key: String(match.output.1), value: String(match.output.2)))
            }
            index += 1
        }
        return nil
    }

    // MARK: - Tables

    private func isTableLine(_ line: String) -> Bool {
        line.trimmingCharacters(in: .whitespaces).hasPrefix("|")
    }

    private func parseTable(_ lines: [String]) -> OrgTable {
        var rows: [[String]] = []
        var hasHeader = false

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.contains("-"), trimmed.wholeMatch(of: tableSeparatorPattern) != nil {
                if rows.count == 1 {
                    hasHeader = true
                }
                continue
            }
            var cells = trimmed.split(separator: "|", omittingEmptySubsequences: false).map {
                $0.trimmingCharacters(in: .whitespaces)
            }
            cells.removeFirst()
            if trimmed.hasSuffix("|"), cells.count > 1 {
                cells.removeLast()
            }
            rows.append(cells)
        }
        return OrgTable(rows: rows, hasHeader: hasHeader)
    }
}
