import SwiftUI

struct AgendaDayCell: View {
    let day: AgendaDay
    let isInMonth: Bool
    let size: CGSize
    let headerHeight: CGFloat
    let chipHeight: CGFloat
    let onToggle: (AgendaEntry) -> Void
    let onSelect: (OrgTodoKeyword, AgendaEntry) -> Void
    let onOpen: (AgendaEntry) -> Void
    let onShowMore: () -> Void

    static let spacing: CGFloat = 2
    static let padding: CGFloat = 3

    var body: some View {
        let isToday = Calendar.current.isDateInToday(day.date)
        let capacity = max(Int((size.height - headerHeight - Self.padding * 2) / (chipHeight + Self.spacing)), 0)
        let overflows = day.entries.count > capacity
        let visibleCount = overflows ? max(capacity - 1, 0) : day.entries.count

        VStack(alignment: .leading, spacing: Self.spacing) {
            Text(day.date.formatted(.dateTime.day()))
                .font(.callout.weight(isToday ? .semibold : .regular))
                .monospacedDigit()
                .foregroundStyle(isToday ? .white : (isInMonth ? .primary : .secondary))
                .frame(minWidth: headerHeight - 4, minHeight: headerHeight - 4)
                .background {
                    if isToday {
                        Circle().fill(.red)
                    }
                }
                .frame(height: headerHeight, alignment: .leading)

            ForEach(day.entries.prefix(visibleCount)) { entry in
                AgendaChip(
                    entry: entry,
                    onToggle: { onToggle(entry) },
                    onSelect: { onSelect($0, entry) },
                    onOpen: { onOpen(entry) }
                )
                .frame(height: chipHeight)
            }

            if overflows {
                Button(action: onShowMore) {
                    Text("+\(day.entries.count - visibleCount) more")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .frame(height: chipHeight)
                .accessibilityHint("Zooms in to show all items")
            }
        }
        .padding(Self.padding)
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .background(isInMonth ? Color.clear : Color.secondary.opacity(0.08))
        .border(.separator, width: 0.5)
        .clipped()
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(day.date.formatted(date: .complete, time: .omitted)))
    }
}
