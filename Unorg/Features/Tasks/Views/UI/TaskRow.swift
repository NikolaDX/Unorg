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

            VStack(alignment: .leading, spacing: 6) {
                Text(section.title)
                    .font(.body)
                    .strikethrough(section.isCompleted)
                    .foregroundStyle(section.isCompleted ? .secondary : .primary)
                    .lineLimit(2)

                if !section.effectiveTags.isEmpty || (!hasPlanning && dateTitle != nil) {
                    HStack(spacing: 8) {
                        if !section.effectiveTags.isEmpty {
                            FlowLayout(spacing: 4, lineSpacing: 4) {
                                ForEach(section.effectiveTags, id: \.self) { tag in
                                    TagChip(name: tag)
                                }
                            }
                        }
                        if !hasPlanning {
                            Spacer(minLength: 0)
                            noteDate
                        }
                    }
                }

                if hasPlanning {
                    HStack(spacing: 10) {
                        if let scheduled = section.scheduled {
                            planningLabel(scheduled.displayString, systemImage: "calendar", tint: .accentColor)
                                .accessibilityLabel("Scheduled: \(scheduled.displayString)")
                        }
                        if let deadline = section.deadline {
                            planningLabel(deadline.displayString, systemImage: "flag.fill", tint: deadline.isPast ? .red : .orange)
                                .accessibilityLabel("Deadline: \(deadline.displayString)")
                        }

                        Spacer(minLength: 8)

                        noteDate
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

    @ViewBuilder
    private var noteDate: some View {
        if let dateTitle {
            Text(dateTitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private var hasPlanning: Bool {
        !section.isCompleted && (section.scheduled != nil || section.deadline != nil)
    }

    private func planningLabel(_ title: String, systemImage: String, tint: Color) -> some View {
        Label(title, systemImage: systemImage)
            .font(.caption.weight(.semibold))
            .foregroundStyle(tint)
            .lineLimit(1)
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
