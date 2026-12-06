import SwiftUI

struct AgendaRow: View {
    let entry: AgendaEntry
    var noteTitle: String?
    let onToggle: () -> Void
    let onSelect: (OrgTodoKeyword) -> Void
    let onOpen: () -> Void
    var onShowDay: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Layout.todoCheckboxSpacing) {
            if let todo = entry.task.todo {
                TodoCheckbox(keyword: todo, onToggle: onToggle, onSelect: onSelect)
            } else {
                Image(systemName: entry.systemImage)
                    .foregroundStyle(entry.tint)
                    .frame(width: Layout.todoCheckboxWidth)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(entry.task.title)
                    .font(.body)
                    .foregroundStyle(entry.isUpcoming ? .secondary : .primary)
                    .lineLimit(2)

                if !entry.task.effectiveTags.isEmpty {
                    FlowLayout(spacing: 4, lineSpacing: 4) {
                        ForEach(entry.task.effectiveTags, id: \.self) { tag in
                            TagChip(name: tag)
                        }
                    }
                }

                HStack(spacing: 6) {
                    Label {
                        Text(dateTitle)
                    } icon: {
                        Image(systemName: entry.systemImage)
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(entry.tint)

                    if entry.isOverdue || entry.isUpcoming {
                        Text(entry.statusTitle)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(entry.tint)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(entry.tint.opacity(0.12), in: .capsule)
                    }

                    Spacer(minLength: 8)

                    if let noteTitle {
                        Text(noteTitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
            .onTapGesture(perform: onOpen)
            .contextMenu {
                if let onShowDay {
                    Button(action: onShowDay) {
                        Label("Go to \(entry.date.formatted(.dateTime.month(.abbreviated).day()))", systemImage: "globe")
                    }
                }
                Button("Open Note", systemImage: "note.text", action: onOpen)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Opens the note")
        }
        .padding(.vertical, 2)
    }

    private var dateTitle: String {
        entry.isTimed
            ? entry.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute())
            : entry.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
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
