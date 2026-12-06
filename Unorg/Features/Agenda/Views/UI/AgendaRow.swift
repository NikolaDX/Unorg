import SwiftUI

struct AgendaRow: View {
    let entry: AgendaEntry
    var noteTitle: String?
    let onToggle: () -> Void
    let onSelect: (OrgTodoKeyword) -> Void
    let onOpen: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Layout.todoCheckboxSpacing) {
            if let todo = entry.task.todo {
                TodoCheckbox(keyword: todo, onToggle: onToggle, onSelect: onSelect)
            } else {
                Image(systemName: entry.systemImage)
                    .foregroundStyle(entry.tint)
                    .frame(width: Layout.todoCheckboxWidth)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(entry.task.title)
                    .font(.body)
                    .lineLimit(2)

                HStack(spacing: 4) {
                    Label {
                        Text(entry.statusTitle)
                    } icon: {
                        Image(systemName: entry.systemImage)
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(entry.tint)
                    .padding(8)
                    .background(entry.tint.opacity(0.12), in: .capsule)

                    if let noteTitle {
                        Text(noteTitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    ForEach(entry.task.effectiveTags, id: \.self) { tag in
                        TagChip(name: tag)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
            .onTapGesture(perform: onOpen)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Opens the note")
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    List {
        AgendaRow(
            entry: AgendaEntry(
                task: NotesIndexService.Section(
                    id: "1",
                    noteID: "2026-12-01",
                    noteDate: .now,
                    headingIndex: 0,
                    title: "Submit report",
                    level: 1,
                    todo: .todo,
                    tags: ["work"],
                    effectiveTags: ["work"],
                    body: [],
                    deadline: OrgTimestamp(date: .now.addingTimeInterval(86_400 * 3))
                ),
                kind: .deadline,
                date: .now.addingTimeInterval(86_400 * 3),
                day: Calendar.current.startOfDay(for: .now),
                isTimed: false,
                status: .upcoming(days: 3)
            ),
            noteTitle: "December 1",
            onToggle: {},
            onSelect: { _ in },
            onOpen: {}
        )
    }
}
