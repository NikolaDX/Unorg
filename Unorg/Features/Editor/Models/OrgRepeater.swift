import Foundation

struct OrgRepeater: Hashable {
    enum Kind: String {
        case cumulate = "+"
        case catchUp = "++"
        case restart = ".+"
    }

    let kind: Kind
    let value: Int
    let unit: Calendar.Component

    init?(token: Substring) {
        guard let match = token.wholeMatch(of: /(\.\+|\+\+|\+)(\d+)([hdwmy])/),
              let kind = Kind(rawValue: String(match.output.1)),
              let value = Int(match.output.2), value > 0,
              let unit = OrgRepeater.component(for: match.output.3) else {
            return nil
        }
        self.kind = kind
        self.value = value
        self.unit = unit
    }

    func advance(_ date: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: unit, value: value, to: date) ?? date
    }

    func next(after date: Date, now: Date = .now, calendar: Calendar = .current) -> Date {
        switch kind {
        case .cumulate:
            return advance(date, calendar: calendar)
        case .catchUp:
            var next = advance(date, calendar: calendar)
            var steps = 0
            while next <= now, steps < 10_000 {
                next = advance(next, calendar: calendar)
                steps += 1
            }
            return next
        case .restart:
            let time = calendar.dateComponents([.hour, .minute], from: date)
            let base = calendar.date(bySettingHour: time.hour ?? 0, minute: time.minute ?? 0, second: 0, of: now) ?? now
            return advance(base, calendar: calendar)
        }
    }

    static func component(for unit: Substring) -> Calendar.Component? {
        switch unit {
        case "h": .hour
        case "d": .day
        case "w": .weekOfYear
        case "m": .month
        case "y": .year
        default: nil
        }
    }
}

extension OrgTimestamp {
    private var suffixTokens: [Substring] {
        suffix?.split(whereSeparator: \.isWhitespace) ?? []
    }

    var repeater: OrgRepeater? {
        suffixTokens.lazy.compactMap(OrgRepeater.init(token:)).first
    }

    var warningDays: Int? {
        for token in suffixTokens {
            guard let match = token.wholeMatch(of: /--?(\d+)([hdwmy])/), let value = Int(match.output.1) else { continue }
            switch match.output.2 {
            case "h": return value / 24
            case "d": return value
            case "w": return value * 7
            case "m": return value * 30
            case "y": return value * 365
            default: continue
            }
        }
        return nil
    }

    func repeated(now: Date = .now) -> OrgTimestamp {
        guard let repeater else { return self }
        var timestamp = self
        timestamp.date = repeater.next(after: date, now: now)
        return timestamp
    }

    func occurrences(in interval: DateInterval) -> [Date] {
        guard let repeater else {
            return interval.start <= date && date < interval.end ? [date] : []
        }
        var result: [Date] = []
        var current = date
        var steps = 0
        while current < interval.end, steps < 10_000 {
            if current >= interval.start {
                result.append(current)
            }
            current = repeater.advance(current)
            steps += 1
        }
        return result
    }
}
