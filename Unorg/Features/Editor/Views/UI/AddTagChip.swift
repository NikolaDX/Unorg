import SwiftUI

struct AddTagChip: View {
    var isCompact = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 3) {
                Image(systemName: "plus")
                    .imageScale(.small)
                if !isCompact {
                    Text("Add tag")
                }
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(.tertiary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .overlay {
                Capsule()
                    .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                    .foregroundStyle(.quaternary)
            }
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add Tag")
    }
}

#Preview {
    HStack {
        AddTagChip {}
        AddTagChip(isCompact: true) {}
    }
}
