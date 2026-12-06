import SwiftUI

struct AgendaMonthHeader: View {
    let month: Date
    let onPick: (Date) -> Void
    let onMove: (Int) -> Void

    @State private var isPickingMonth = false

    var body: some View {
        HStack(spacing: 12) {
            Button {
                isPickingMonth = true
            } label: {
                HStack(spacing: 6) {
                    Text(month.formatted(.dateTime.month(.wide).year()))
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.primary)
                    Image(systemName: "chevron.down")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.tint)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Choose a month and year")
            .popover(isPresented: $isPickingMonth) {
                MonthPicker(month: month, onSelect: onPick)
                    .presentationCompactAdaptation(.popover)
            }

            Spacer()

            Group {
                Button("Previous Month", systemImage: "chevron.left") {
                    onMove(-1)
                }
                Button("Next Month", systemImage: "chevron.right") {
                    onMove(1)
                }
            }
            .labelStyle(.iconOnly)
            .font(.title3.weight(.semibold))
            .buttonStyle(.bordered)
            .buttonBorderShape(.circle)
            .controlSize(.large)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
}

#Preview {
    AgendaMonthHeader(month: .now, onPick: { _ in }, onMove: { _ in })
}
