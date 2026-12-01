import Foundation

struct DailyNote: Identifiable, Hashable {
    let id: String
    let date: Date
    let fileURL: URL
    var preview: String

    init(date: Date, directory: URL, preview: String = "") {
        let day = Calendar.current.startOfDay(for: date)
        self.id = Self.dayKey(for: day)
        self.date = day
        self.fileURL = directory.appending(path: "\(id).\(DocumentConstants.fileExtension)")
        self.preview = preview
    }

    init?(fileURL: URL) {
        guard fileURL.pathExtension == DocumentConstants.fileExtension,
              let date = Self.keyFormatter.date(from: fileURL.deletingPathExtension().lastPathComponent) else {
            return nil
        }
        self.init(date: date, directory: fileURL.deletingLastPathComponent())
    }

    var title: String {
        if Calendar.current.isDate(date, equalTo: .now, toGranularity: .year) {
            return date.formatted(.dateTime.month(.wide).day())
        }
        return date.formatted(.dateTime.month(.wide).day().year())
    }

    var weekday: String {
        date.formatted(.dateTime.weekday(.wide))
    }

    var isToday: Bool {
        Calendar.current.isDateInToday(date)
    }

    static func dayKey(for date: Date) -> String {
        keyFormatter.string(from: date)
    }

    private static let keyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}
