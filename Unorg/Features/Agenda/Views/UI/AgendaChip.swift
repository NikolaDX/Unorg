import SwiftUI

struct AgendaChip: View {
    let entry: AgendaEntry
    let onToggle: () -> Void
    let onSelect: (OrgTodoKeyword) -> Void
    let onOpen: () -> Void

    var body: some View {
        let tint = entry.tint

        HStack(spacing: 3) {
            if let todo = entry.task.todo {
                Button(action: onToggle) {
                    Image(systemName: todo.systemImage)
                        .imageScale(.small)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(todo.title))
            } else {
                Image(systemName: entry.systemImage)
                    .imageScale(.small)
            }
            if entry.isTimed {
                Text(entry.date.formatted(date: .omitted, time: .shortened))
                    .monospacedDigit()
                    .foregroundStyle(tint.opacity(0.8))
            }
            Text(entry.task.title)
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(tint)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(tint.opacity(0.22), in: .rect(cornerRadius: 4))
        .contentShape(.rect)
        .onTapGesture(perform: onOpen)
        .agendaEntryMenu(entry, onSelect: onSelect, onOpen: onOpen)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(Text(entry.statusTitle))
    }
}
