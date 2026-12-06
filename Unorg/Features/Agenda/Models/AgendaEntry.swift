import Foundation

struct AgendaEntry: Identifiable, Hashable {
    enum Kind: Hashable {
        case scheduled
        case deadline
    }

    enum Status: Hashable {
        case onTime
        case overdue(days: Int)
        case upcoming(days: Int)
    }

    let task: NotesIndexService.Section
    let kind: Kind
    let date: Date
    let day: Date
    let isTimed: Bool
    let status: Status

    var id: String {
        "\(task.id)|\(kind)|\(date.timeIntervalSinceReferenceDate)|\(day.timeIntervalSinceReferenceDate)"
    }

    var isOverdue: Bool {
        if case .overdue = status { return true }
        return false
    }

    var isUpcoming: Bool {
        if case .upcoming = status { return true }
        return false
    }

    var isCarriedOver: Bool {
        !Calendar.current.isDate(date, inSameDayAs: day)
    }

    var systemImage: String {
        if isUpcoming { return "exclamationmark.triangle.fill" }
        switch kind {
        case .scheduled: return "calendar"
        case .deadline: return "flag.fill"
        }
    }

    var statusTitle: LocalizedStringResource {
        let time = date.formatted(date: .omitted, time: .shortened)
        switch (kind, status) {
        case (.scheduled, .overdue(let days)):
            return "Scheduled \(days)d ago"
        case (.scheduled, _):
            return isTimed ? "Scheduled \(time)" : "Scheduled"
        case (.deadline, .overdue(let days)):
            return "Overdue by \(days)d"
        case (.deadline, .upcoming(let days)):
            return "Due in \(days)d"
        case (.deadline, .onTime):
            return isTimed ? "Deadline \(time)" : "Deadline"
        }
    }

    static func areInAgendaOrder(_ lhs: AgendaEntry, _ rhs: AgendaEntry) -> Bool {
        lhs.sortKey < rhs.sortKey
    }

    private var sortKey: (Date, Int, Date, Int, Int, Int) {
        (
            day,
            isTimed ? 0 : 1,
            isTimed ? date : .distantPast,
            statusRank,
            kind == .deadline ? 0 : 1,
            task.priority.rawValue
        )
    }

    private var statusRank: Int {
        switch status {
        case .overdue(let days): -days
        case .onTime: 0
        case .upcoming(let days): days
        }
    }
}

struct AgendaDay: Identifiable, Hashable {
    let date: Date
    let entries: [AgendaEntry]

    var id: Date { date }
}
