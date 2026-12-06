import Foundation

final class AgendaService {
    static let shared = AgendaService()

    private let index: NotesIndexService

    init(index: NotesIndexService = .shared) {
        self.index = index
    }

    func days(from start: Date, count: Int, includingEmpty: Bool = false, now: Date = .now) -> [AgendaDay] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: start)
        let end = calendar.date(byAdding: .day, value: count, to: start) ?? start
        let grouped = Dictionary(grouping: entries(in: DateInterval(start: start, end: end), now: now), by: \.day)

        return (0..<count).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            let entries = grouped[day] ?? []
            guard includingEmpty || !entries.isEmpty else { return nil }
            return AgendaDay(date: day, entries: entries)
        }
    }

    func entries(in interval: DateInterval, now: Date = .now) -> [AgendaEntry] {
        let today = Calendar.current.startOfDay(for: now)
        let includesToday = interval.start <= today && today < interval.end

        var entries: [AgendaEntry] = []
        for task in index.sectionsByNote.values.joined() where !task.isCompleted {
            if let scheduled = task.scheduled {
                entries += Self.entries(for: task, timestamp: scheduled, kind: .scheduled, in: interval, today: today, includesToday: includesToday)
            }
            if let deadline = task.deadline {
                entries += Self.entries(for: task, timestamp: deadline, kind: .deadline, in: interval, today: today, includesToday: includesToday)
            }
        }
        return entries.sorted(by: AgendaEntry.areInAgendaOrder)
    }

    private static func entries(
        for task: NotesIndexService.Section,
        timestamp: OrgTimestamp,
        kind: AgendaEntry.Kind,
        in interval: DateInterval,
        today: Date,
        includesToday: Bool
    ) -> [AgendaEntry] {
        let calendar = Calendar.current
        var result: [AgendaEntry] = []
        var coversToday = false

        for date in timestamp.occurrences(in: interval) {
            let day = calendar.startOfDay(for: date)
            coversToday = coversToday || day == today
            let status: AgendaEntry.Status = day < today ? .overdue(days: days(from: day, to: today)) : .onTime
            result.append(AgendaEntry(task: task, kind: kind, date: date, day: day, isTimed: timestamp.includesTime, status: status))
        }

        guard includesToday, !coversToday else { return result }

        let pendingDay = calendar.startOfDay(for: timestamp.date)
        if pendingDay < today {
            let status = AgendaEntry.Status.overdue(days: days(from: pendingDay, to: today))
            result.append(AgendaEntry(task: task, kind: kind, date: timestamp.date, day: today, isTimed: false, status: status))
        } else if kind == .deadline {
            let remaining = days(from: today, to: pendingDay)
            let warningDays = timestamp.warningDays ?? AgendaConstants.deadlineWarningDays
            if remaining > 0, remaining <= warningDays {
                result.append(AgendaEntry(task: task, kind: kind, date: timestamp.date, day: today, isTimed: false, status: .upcoming(days: remaining)))
            }
        }
        return result
    }

    private static func days(from start: Date, to end: Date) -> Int {
        Calendar.current.dateComponents([.day], from: start, to: end).day ?? 0
    }
}
