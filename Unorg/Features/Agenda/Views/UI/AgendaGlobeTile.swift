import SwiftUI

struct AgendaGlobeTile: View {
    let day: AgendaDay
    let isFocused: Bool
    let isInMonth: Bool
    let showsChips: Bool

    private static let chipLimit = 2
    private static let dotLimit = 4

    var body: some View {
        let calendar = Calendar.current
        let isToday = calendar.isDateInToday(day.date)
        let isFirstOfMonth = calendar.component(.day, from: day.date) == 1
        let entries = day.entries.filter { !$0.isUpcoming }

        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 3) {
                Text(day.date.formatted(.dateTime.day()))
                    .font(.callout.weight(isToday || isFocused ? .bold : .medium))
                    .monospacedDigit()
                    .foregroundStyle(isToday ? .red : (isInMonth ? .primary : .secondary))
                if isFirstOfMonth {
                    Text(day.date.formatted(.dateTime.month(.abbreviated)))
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.tint)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)

            if showsChips {
                ForEach(entries.prefix(Self.chipLimit)) { entry in
                    Text(entry.task.title)
                        .font(.caption2.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(entry.tint.opacity(0.25), in: .rect(cornerRadius: 3))
                }
                if entries.count > Self.chipLimit {
                    Text("+\(entries.count - Self.chipLimit)")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            } else if !entries.isEmpty {
                HStack(spacing: 3) {
                    ForEach(entries.prefix(Self.dotLimit)) { entry in
                        Circle()
                            .fill(entry.tint)
                            .frame(width: 7, height: 7)
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(5)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.secondary.opacity(isInMonth ? 0.16 : 0.07))
        }
        .overlay {
            if isFocused {
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(.tint, lineWidth: 2.5)
            }
        }
    }
}

#Preview {
    AgendaGlobeTile(
        day: AgendaDay(date: .now, entries: []),
        isFocused: true,
        isInMonth: true,
        showsChips: true
    )
    .frame(width: 72, height: 72)
}
