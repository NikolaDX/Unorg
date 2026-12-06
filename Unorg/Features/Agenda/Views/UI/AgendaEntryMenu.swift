import SwiftUI

extension View {
    func agendaEntryMenu(
        _ entry: AgendaEntry,
        onSelect: @escaping (OrgTodoKeyword) -> Void,
        onOpen: @escaping () -> Void
    ) -> some View {
        contextMenu {
            if let todo = entry.task.todo {
                Picker("State", selection: Binding(get: { todo }, set: onSelect)) {
                    ForEach(OrgTodoKeyword.allCases) { keyword in
                        Label {
                            Text(keyword.title)
                        } icon: {
                            Image(systemName: keyword.systemImage)
                        }
                        .tag(keyword)
                    }
                }
            }
            Button("Open Note", systemImage: "note.text", action: onOpen)
        }
    }
}
