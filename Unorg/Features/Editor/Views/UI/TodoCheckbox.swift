import SwiftUI

struct TodoCheckbox: View {
    let keyword: OrgTodoKeyword
    let onToggle: () -> Void
    let onSelect: (OrgTodoKeyword) -> Void

    @ScaledMetric(relativeTo: .body) private var lineHeight: CGFloat = 22

    var body: some View {
        Menu {
            Picker("State", selection: Binding(get: { keyword }, set: onSelect)) {
                ForEach(OrgTodoKeyword.allCases) { keyword in
                    Label {
                        Text(keyword.title)
                    } icon: {
                        Image(systemName: keyword.systemImage)
                    }
                    .tag(keyword)
                }
            }
        } label: {
            Image(systemName: keyword.systemImage)
                .font(.title3)
                .foregroundStyle(keyword.tint)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: Layout.todoCheckboxWidth, height: lineHeight)
                .contentShape(.rect)
        } primaryAction: {
            onToggle()
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .sensoryFeedback(.success, trigger: keyword.isDone) { _, isDone in isDone }
        .accessibilityLabel(Text(keyword.title))
        .accessibilityHint("Double-tap to toggle done. Long-press for more states.")
    }
}

#Preview {
    HStack {
        ForEach(OrgTodoKeyword.allCases) { keyword in
            TodoCheckbox(keyword: keyword, onToggle: {}, onSelect: { _ in })
        }
    }
}
