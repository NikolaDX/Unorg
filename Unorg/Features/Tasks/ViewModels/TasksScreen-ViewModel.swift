import SwiftUI
import os

extension TasksScreen {
    @Observable
    final class ViewModel {
        var searchText = ""
        var searchTags: [TagToken] = []
        var showsTags = true
        var showsCompleted = false

        private let service: DailyNotesService
        private let index: NotesIndexService
        private let logger = Logger(subsystem: "Unorg", category: "Tasks")

        init(service: DailyNotesService = .shared, index: NotesIndexService = .shared) {
            self.service = service
            self.index = index
        }

        var results: NotesIndexService.SearchResults {
            index.todos(text: trimmedSearchText, tags: searchTags.map(\.name))
        }

        var openTasks: [NotesIndexService.Section] {
            results.notes.flatMap(\.sections).enumerated()
                .sorted { lhs, rhs in
                    let (lhsPriority, rhsPriority) = (lhs.element.priority, rhs.element.priority)
                    if lhsPriority != rhsPriority { return lhsPriority < rhsPriority }
                    let (lhsDate, rhsDate) = (lhs.element.nearestPlanningDate, rhs.element.nearestPlanningDate)
                    if lhsDate != rhsDate { return lhsDate < rhsDate }
                    return lhs.offset < rhs.offset
                }
                .map(\.element)
        }

        var doneTasks: [NotesIndexService.Section] {
            results.completed
        }

        var tags: [NotesIndexService.TagSummary] {
            index.todoTags
        }

        var isFiltering: Bool {
            !trimmedSearchText.isEmpty || !searchTags.isEmpty
        }

        var matchingTags: [NotesIndexService.TagSummary] {
            guard !trimmedSearchText.isEmpty else { return [] }
            let selected = Set(searchTags.map(\.name))
            let query = trimmedSearchText.trimmingPrefix("#")
            return tags.filter { !selected.contains($0.name) && (query.isEmpty || $0.name.localizedStandardContains(query)) }
        }

        func note(for id: DailyNote.ID) -> DailyNote? {
            service.notes.first { $0.id == id }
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

        func toggle(_ section: NotesIndexService.Section) {
            guard let todo = section.todo else { return }
            setTodo(todo.isDone ? .todo : .done, for: section)
        }

        func setTodo(_ keyword: OrgTodoKeyword, for section: NotesIndexService.Section) {
            guard let headingIndex = section.headingIndex, keyword != section.todo else { return }
            Task {
                do {
                    try await service.setTodo(keyword, noteID: section.noteID, headingIndex: headingIndex)
                } catch {
                    logger.error("Updating task failed: \(error.localizedDescription)")
                }
            }
        }

        private var trimmedSearchText: String {
            searchText.trimmingCharacters(in: .whitespaces)
        }
    }
}
