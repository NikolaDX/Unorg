import SwiftUI

struct PlanningChips: View {
    let block: OrgBlock
    let onEditScheduled: () -> Void
    let onEditDeadline: () -> Void

    private var isDone: Bool {
        block.todo?.isDone ?? false
    }

    var body: some View {
        Group {
            if let scheduled = block.scheduled {
                Button(action: onEditScheduled) {
                    chip(scheduled.displayString, systemImage: "calendar", tint: .accentColor)
                }
                .accessibilityLabel("Scheduled: \(scheduled.displayString)")
            }
            if let deadline = block.deadline {
                let isOverdue = deadline.isPast && !isDone
                Button(action: onEditDeadline) {
                    chip(deadline.displayString, systemImage: "flag.fill", tint: isOverdue ? .red : .orange)
                }
                .accessibilityLabel("Deadline: \(deadline.displayString)")
            }
            if let closed = block.closed, isDone {
                chip(closed.displayString, systemImage: "checkmark", tint: .secondary)
                    .accessibilityLabel("Completed: \(closed.displayString)")
            }
        }
        .buttonStyle(.plain)
    }

    private func chip(_ title: String, systemImage: String, tint: Color) -> some View {
        Label(title, systemImage: systemImage)
            .font(.caption.weight(.medium))
            .foregroundStyle(tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(tint.opacity(0.12), in: .capsule)
    }
}

#Preview {
    HStack {
        PlanningChips(
            block: OrgBlock(
                kind: .heading,
                level: 1,
                text: "Task",
                todo: .todo,
                scheduled: OrgTimestamp(date: .now),
                deadline: OrgTimestamp(date: .now.addingTimeInterval(-86_400 * 2))
            ),
            onEditScheduled: {},
            onEditDeadline: {}
        )
    }
}
