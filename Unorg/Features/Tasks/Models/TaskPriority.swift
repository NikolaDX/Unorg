import Foundation

enum TaskPriority: Int, Comparable {
    case urgent
    case next
    case dueToday
    case planned
    case todo
    case waiting

    static func < (lhs: TaskPriority, rhs: TaskPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

extension NotesIndexService.Section {
    var priority: TaskPriority {
        let calendar = Calendar.current
        let endOfToday = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: .now)) ?? .now

        if todo == .waiting { return .waiting }
        if let deadline = deadline?.date, deadline < endOfToday { return .urgent }
        if todo == .next { return .next }
        if let scheduled = scheduled?.date, scheduled < endOfToday { return .dueToday }
        if deadline != nil || scheduled != nil { return .planned }
        return .todo
    }

    var nearestPlanningDate: Date {
        [deadline?.date, scheduled?.date].compactMap { $0 }.min() ?? .distantFuture
    }
}
