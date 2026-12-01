import Foundation

struct OrgTimestamp: Hashable {
    var date: Date
    var includesTime: Bool
    var isActive = true
    var suffix: String?

    nonisolated(unsafe) static let pattern = /([<\[])(\d{4})-(\d{2})-(\d{2})(?:[ \t]+[^\s\d>\]]+)?(?:[ \t]+(\d{1,2}):(\d{2}))?((?:[ \t]+[.+\-]{1,2}\d+[hdwmy])*)[ \t]*[>\]]/

    init(date: Date, includesTime: Bool = false, isActive: Bool = true, suffix: String? = nil) {
        self.date = date
        self.includesTime = includesTime
        self.isActive = isActive
        self.suffix = suffix
    }

    init?(orgString: String) {
        guard let match = try? Self.pattern.wholeMatch(in: orgString.trimmingCharacters(in: .whitespaces)) else {
            return nil
        }
        var components = DateComponents()
        components.year = Int(match.output.2)
        components.month = Int(match.output.3)
        components.day = Int(match.output.4)
        if let hour = match.output.5, let minute = match.output.6 {
            components.hour = Int(hour)
            components.minute = Int(minute)
        }
        guard let date = Calendar.current.date(from: components) else { return nil }

        let suffix = match.output.7.trimmingCharacters(in: .whitespaces)
        self.init(
            date: date,
            includesTime: match.output.5 != nil,
            isActive: match.output.1 == "<",
            suffix: suffix.isEmpty ? nil : suffix
        )
    }

    var orgString: String {
        let formatter = includesTime ? Self.dateTimeFormatter : Self.dateFormatter
        var body = formatter.string(from: date)
        if let suffix, !suffix.isEmpty {
            body += " " + suffix
        }
        return isActive ? "<\(body)>" : "[\(body)]"
    }

    var displayString: String {
        let calendar = Calendar.current
        let day: String
        if calendar.isDateInToday(date) {
            day = String(localized: "Today")
        } else if calendar.isDateInTomorrow(date) {
            day = String(localized: "Tomorrow")
        } else if calendar.isDateInYesterday(date) {
            day = String(localized: "Yesterday")
        } else if calendar.isDate(date, equalTo: .now, toGranularity: .year) {
            day = date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        } else {
            day = date.formatted(.dateTime.month(.abbreviated).day().year())
        }
        guard includesTime else { return day }
        return "\(day), \(date.formatted(date: .omitted, time: .shortened))"
    }

    var isPast: Bool {
        date < Calendar.current.startOfDay(for: .now)
    }

    static func ranges(in text: String) -> [NSRange] {
        text.matches(of: pattern).map { NSRange($0.range, in: text) }
    }

    static func replacingTimestamps(in text: String) -> String {
        let result = NSMutableString(string: text)
        for range in ranges(in: text).reversed() {
            let timestamp = OrgTimestamp(orgString: result.substring(with: range))
            result.replaceCharacters(in: range, with: timestamp?.displayString ?? "")
        }
        return result as String
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd EEE"
        return formatter
    }()

    private static let dateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd EEE HH:mm"
        return formatter
    }()
}
