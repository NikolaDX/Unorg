import SwiftUI

struct TaskRow: View {
    let section: NotesIndexService.Section
    var dateTitle: String?
    let onToggle: () -> Void
    let onSelect: (OrgTodoKeyword) -> Void
    let onOpen: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Layout.todoCheckboxSpacing) {
            if let todo = section.todo {
                TodoCheckbox(keyword: todo, onToggle: onToggle, onSelect: onSelect)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(section.title)
                    .font(.body)
                    .strikethrough(section.isCompleted)
                    .foregroundStyle(section.isCompleted ? .secondary : .primary)
                    .lineLimit(2)

                if dateTitle != nil || hasPlanning || !section.effectiveTags.isEmpty {
                    FlowLayout(spacing: 4, lineSpacing: 4) {
                        if let dateTitle {
                            Text(dateTitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if let scheduled = section.scheduled, !section.isCompleted {
                            planningChip(scheduled.displayString, systemImage: "calendar", tint: .accentColor)
                                .accessibilityLabel("Scheduled: \(scheduled.displayString)")
                        }
                        if let deadline = section.deadline, !section.isCompleted {
                            planningChip(deadline.displayString, systemImage: "flag.fill", tint: deadline.isPast ? .red : .orange)
                                .accessibilityLabel("Deadline: \(deadline.displayString)")
                        }
                        ForEach(section.effectiveTags, id: \.self) { tag in
                            TagChip(name: tag)
                        }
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

    private var hasPlanning: Bool {
        !section.isCompleted && (section.scheduled != nil || section.deadline != nil)
    }

    private func planningChip(_ title: String, systemImage: String, tint: Color) -> some View {
        Label(title, systemImage: systemImage)
            .font(.caption.weight(.medium))
            .foregroundStyle(tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(tint.opacity(0.12), in: .capsule)
    }
}

#Preview {
    List {
        TaskRow(
            section: NotesIndexService.Section(
                id: "1",
                noteID: "2026-12-01",
                noteDate: .now,
                headingIndex: 0,
                title: "Call the bank",
                level: 1,
                todo: .todo,
                tags: ["errands"],
                effectiveTags: ["errands"],
                body: []
            ),
            dateTitle: "December 1",
            onToggle: {},
            onSelect: { _ in },
            onOpen: {}
        )
    }
}
