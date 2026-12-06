import SwiftUI
import os

extension NotesScreen {
    @Observable
    final class ViewModel {
        enum State: Equatable {
            case loading
            case failed(String)
            case loaded
        }

        enum Detail {
            case note
            case tasks
            case agenda
        }

        struct MonthSection: Identifiable {
            let id: String
            let title: String
            let notes: [DailyNote]
        }

        var selection: SidebarItem? {
            didSet {
                if selection != nil {
                    detail = .note
                }
            }
        }
        private(set) var detail = Detail.note
        var searchText = ""
        var searchTags: [TagToken] = []
        var showsTags = true
        var showsCompleted = false
        private(set) var state: State = .loading

        private var todayNoteID: DailyNote.ID?
        private let service: DailyNotesService
        private let index: NotesIndexService
        private let logger = Logger(subsystem: "Unorg", category: "Notes")

        init(service: DailyNotesService = .shared, index: NotesIndexService = .shared) {
            self.service = service
            self.index = index
        }

        // MARK: - Notes

        var notes: [DailyNote] {
            service.notes
        }

        var selectedNote: DailyNote? {
            selection.flatMap { note(for: $0.noteID) }
        }

        func note(for id: DailyNote.ID) -> DailyNote? {
            notes.first { $0.id == id }
        }

        var sections: [MonthSection] {
            let calendar = Calendar.current
            var sections: [MonthSection] = []
            for note in notes {
                let month = calendar.dateComponents([.year, .month], from: note.date)
                let id = "\(month.year ?? 0)-\(month.month ?? 0)"
                if sections.last?.id == id {
                    let last = sections.removeLast()
                    sections.append(MonthSection(id: id, title: last.title, notes: last.notes + [note]))
                } else {
                    sections.append(MonthSection(id: id, title: Self.monthTitle(for: note.date), notes: [note]))
                }
            }
            return sections
        }

        // MARK: - Tags & search

        var tags: [NotesIndexService.TagSummary] {
            index.tags
        }

        var isSearching: Bool {
            !trimmedSearchText.isEmpty || !searchTags.isEmpty
        }

        var searchResults: NotesIndexService.SearchResults {
            index.search(text: trimmedSearchText, tags: searchTags.map(\.name))
        }

        var matchingTags: [NotesIndexService.TagSummary] {
            guard !trimmedSearchText.isEmpty else { return [] }
            let selected = Set(searchTags.map(\.name))
            return index.tags(matching: trimmedSearchText).filter { !selected.contains($0.name) }
        }

        func showTag(_ name: String) {
            searchTags = [TagToken(name: name)]
            searchText = ""
        }

        func addSearchTag(_ name: String) {
            if !searchTags.contains(where: { $0.name == name }) {
                searchTags.append(TagToken(name: name))
            }
            searchText = ""
        }

        func searchDidEnd() {
            if case .section(let noteID, _) = selection {
                selection = .note(noteID)
            }
        }

        // MARK: - Tasks & agenda

        func show(_ detail: Detail) {
            selection = nil
            self.detail = detail
        }

        func open(_ section: NotesIndexService.Section) {
            selection = .section(noteID: section.noteID, headingIndex: section.headingIndex)
        }

        private var trimmedSearchText: String {
            searchText.trimmingCharacters(in: .whitespaces)
        }

        // MARK: - Loading

        func load() async {
            state = .loading
            do {
                try await service.loadAll()
                let today = try await service.ensureNote()
                todayNoteID = today.id
                selection = .note(today.id)
                state = .loaded
            } catch {
                logger.error("Loading notes failed: \(error.localizedDescription)")
                state = .failed(error.localizedDescription)
            }
        }

        func refreshForToday() async {
            guard state == .loaded else { return }
            do {
                let today = try await service.ensureNote()
                guard today.id != todayNoteID else { return }
                let wasOnToday = detail == .note && (selection == nil || selection?.noteID == todayNoteID)
                todayNoteID = today.id
                if wasOnToday {
                    selection = .note(today.id)
                }
            } catch {
                logger.error("Creating today's note failed: \(error.localizedDescription)")
            }
        }

        func noteDidSave(_ document: OrgDocument, noteID: DailyNote.ID) {
            service.noteDidSave(noteID, document: document)
        }

        private static func monthTitle(for date: Date) -> String {
            if Calendar.current.isDate(date, equalTo: .now, toGranularity: .year) {
                return date.formatted(.dateTime.month(.wide))
            }
            return date.formatted(.dateTime.month(.wide).year())
        }
    }
}
