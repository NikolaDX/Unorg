import SwiftUI
import os

extension AgendaScreen {
    @Observable
    final class ViewModel {
        private(set) var displayedMonth = ViewModel.startOfMonth(for: .now)
        private(set) var listDayCount = AgendaConstants.listPageDays
        private(set) var todayRequest = UUID()

        private let agenda: AgendaService
        private let service: DailyNotesService
        private let logger = Logger(subsystem: "Unorg", category: "Agenda")

        init(agenda: AgendaService = .shared, service: DailyNotesService = .shared) {
            self.agenda = agenda
            self.service = service
        }

        var listDays: [AgendaDay] {
            agenda.days(from: .now, count: listDayCount)
        }

        var monthGrid: [AgendaDay] {
            let calendar = Calendar.current
            guard let month = calendar.dateInterval(of: .month, for: displayedMonth),
                  let firstWeek = calendar.dateInterval(of: .weekOfYear, for: month.start),
                  let lastWeek = calendar.dateInterval(of: .weekOfYear, for: month.end.addingTimeInterval(-1)) else {
                return []
            }
            let count = calendar.dateComponents([.day], from: firstWeek.start, to: lastWeek.end).day ?? 35
            return agenda.days(from: firstWeek.start, count: count, includingEmpty: true)
        }

        func isInDisplayedMonth(_ day: Date) -> Bool {
            Calendar.current.isDate(day, equalTo: displayedMonth, toGranularity: .month)
        }

        func loadMoreDays() {
            listDayCount += AgendaConstants.listPageDays
        }

        func moveMonth(by months: Int) {
            let month = Calendar.current.date(byAdding: .month, value: months, to: displayedMonth) ?? displayedMonth
            displayedMonth = Self.startOfMonth(for: month)
        }

        func days(from start: Date, count: Int) -> [AgendaDay] {
            agenda.days(from: start, count: count, includingEmpty: true)
        }

        func showMonth(_ date: Date) {
            displayedMonth = Self.startOfMonth(for: date)
        }

        func goToToday() {
            displayedMonth = Self.startOfMonth(for: .now)
            todayRequest = UUID()
        }

        func note(for id: DailyNote.ID) -> DailyNote? {
            service.notes.first { $0.id == id }
        }

        func toggle(_ entry: AgendaEntry) {
            guard let todo = entry.task.todo else { return }
            setTodo(todo.isDone ? .todo : .done, for: entry)
        }

        func setTodo(_ keyword: OrgTodoKeyword, for entry: AgendaEntry) {
            guard let headingIndex = entry.task.headingIndex, keyword != entry.task.todo else { return }
            Task {
                do {
                    try await service.setTodo(keyword, noteID: entry.task.noteID, headingIndex: headingIndex)
                } catch {
                    logger.error("Updating agenda item failed: \(error.localizedDescription)")
                }
            }
        }

        private static func startOfMonth(for date: Date) -> Date {
            Calendar.current.dateInterval(of: .month, for: date)?.start ?? Calendar.current.startOfDay(for: date)
        }
    }
}
