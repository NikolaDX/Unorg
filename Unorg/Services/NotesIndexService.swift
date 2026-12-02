import Foundation

@Observable
final class NotesIndexService {
    static let shared = NotesIndexService()

    struct Section: Identifiable, Hashable {
        let id: String
        let noteID: String
        let noteDate: Date
        let headingIndex: Int?
        let title: String
        let level: Int
        let todo: OrgTodoKeyword?
        let tags: [String]
        let effectiveTags: [String]
        let body: [String]
        var scheduled: OrgTimestamp? = nil
        var deadline: OrgTimestamp? = nil

        var isCompleted: Bool {
            todo?.isDone ?? false
        }
    }

    struct TagSummary: Identifiable, Hashable {
        let name: String
        let count: Int
        let lastUsed: Date
        var id: String { name }
    }

    struct NoteResults: Identifiable {
        let noteID: String
        let sections: [Section]
        var id: String { noteID }
    }

    struct SearchResults {
        var notes: [NoteResults] = []
        var completed: [Section] = []

        var isEmpty: Bool {
            notes.isEmpty && completed.isEmpty
        }
    }

    private(set) var sectionsByNote: [String: [Section]] = [:]
    private(set) var tags: [TagSummary] = []

    func reset() {
        sectionsByNote = [:]
        tags = []
    }

    func update(noteID: String, date: Date, document: OrgDocument) {
        sectionsByNote[noteID] = Self.sections(of: document, noteID: noteID, date: date)
        rebuildTags()
    }

    func tags(matching text: String) -> [TagSummary] {
        let query = text.trimmingCharacters(in: .whitespaces).trimmingPrefix("#")
        guard !query.isEmpty else { return tags }
        return tags.filter { $0.name.localizedStandardContains(query) }
    }

    var todoTags: [TagSummary] {
        let names = Set(sectionsByNote.values.joined().filter { $0.todo != nil }.flatMap(\.effectiveTags).map { $0.lowercased() })
        return tags.filter { names.contains($0.name) }
    }

    func search(text: String, tags filterTags: [String]) -> SearchResults {
        let query = text.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty || !filterTags.isEmpty else { return SearchResults() }
        return results(text: query, tags: filterTags) { _ in true }
    }

    func todos(text: String, tags filterTags: [String]) -> SearchResults {
        results(text: text.trimmingCharacters(in: .whitespaces), tags: filterTags) { $0.todo != nil }
    }

    private func results(text query: String, tags filterTags: [String], including include: (Section) -> Bool) -> SearchResults {
        let wantedTags = Set(filterTags.map { $0.lowercased() })
        var results = SearchResults()
        for noteID in sectionsByNote.keys.sorted(by: >) {
            let matches = (sectionsByNote[noteID] ?? []).filter { section in
                guard include(section) else { return false }
                guard wantedTags.isSubset(of: section.effectiveTags.map { $0.lowercased() }) else { return false }
                guard !query.isEmpty else { return true }
                return section.title.localizedStandardContains(query)
                    || section.body.contains { $0.localizedStandardContains(query) }
                    || section.effectiveTags.contains { $0.localizedStandardContains(query) }
            }
            let open = matches.filter { !$0.isCompleted }
            if !open.isEmpty {
                results.notes.append(NoteResults(noteID: noteID, sections: open))
            }
            results.completed += matches.filter(\.isCompleted)
        }
        return results
    }

    private func rebuildTags() {
        var counts: [String: (count: Int, lastUsed: Date)] = [:]
        for section in sectionsByNote.values.joined() {
            for tag in section.tags {
                let key = tag.lowercased()
                let current = counts[key] ?? (0, .distantPast)
                counts[key] = (current.count + 1, max(current.lastUsed, section.noteDate))
            }
        }
        tags = counts
            .map { TagSummary(name: $0.key, count: $0.value.count, lastUsed: $0.value.lastUsed) }
            .sorted { ($0.lastUsed, $1.name) > ($1.lastUsed, $0.name) }
    }

    private static func sections(of document: OrgDocument, noteID: String, date: Date) -> [Section] {
        var sections: [Section] = []
        var ancestors: [(level: Int, tags: [String])] = []
        var headingIndex: Int?
        var heading: OrgBlock?
        var effectiveTags: [String] = []
        var body: [String] = []

        func flush() {
            let title = heading.map { OrgTimestamp.replacingTimestamps(in: $0.text) } ?? ""
            guard heading != nil || !body.isEmpty else { return }
            sections.append(Section(
                id: "\(noteID)#\(headingIndex.map(String.init) ?? "top")",
                noteID: noteID,
                noteDate: date,
                headingIndex: headingIndex,
                title: title,
                level: heading?.level ?? 0,
                todo: heading?.todo,
                tags: heading?.tags ?? [],
                effectiveTags: effectiveTags,
                body: body,
                scheduled: heading?.scheduled,
                deadline: heading?.deadline
            ))
        }

        for block in document.blocks {
            switch block.kind {
            case .heading:
                flush()
                ancestors.removeAll { $0.level >= block.level }
                effectiveTags = OrgTag.merged(ancestors.flatMap(\.tags), block.tags)
                headingIndex = (headingIndex ?? -1) + 1
                heading = block
                body = []
                ancestors.append((block.level, block.tags))
            case .paragraph:
                let line = OrgTimestamp.replacingTimestamps(in: block.text).trimmingCharacters(in: .whitespaces)
                if !line.isEmpty {
                    body.append(line)
                }
            case .table:
                for row in block.table?.rows ?? [] {
                    let line = row.filter { !$0.isEmpty }.joined(separator: " · ")
                    if !line.isEmpty {
                        body.append(line)
                    }
                }
            }
        }
        flush()
        return sections
    }
}
