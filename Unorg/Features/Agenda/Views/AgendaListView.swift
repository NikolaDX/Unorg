import SwiftUI

struct AgendaListView: View {
    let viewModel: AgendaScreen.ViewModel
    let onOpen: (NotesIndexService.Section) -> Void

    var body: some View {
        let days = viewModel.listDays

        List {
            ForEach(days) { day in
                Section {
                    ForEach(day.entries) { entry in
                        AgendaRow(
                            entry: entry,
                            noteTitle: viewModel.note(for: entry.task.noteID)?.title,
                            onToggle: { viewModel.toggle(entry) },
                            onSelect: { viewModel.setTodo($0, for: entry) },
                            onOpen: { onOpen(entry.task) }
                        )
                    }
                } header: {
                    Text(title(for: day.date))
                }
            }

            if !days.isEmpty {
                Section {
                    Button("Show More Days", systemImage: "chevron.down") {
                        viewModel.loadMoreDays()
                    }
                }
            }
        }
        .animation(.default, value: days)
        .overlay {
            if days.isEmpty {
                ContentUnavailableView {
                    Label("Nothing Scheduled", systemImage: "calendar")
                } description: {
                    Text("Scheduled tasks and deadlines from your notes appear here.")
                } actions: {
                    Button("Show More Days") {
                        viewModel.loadMoreDays()
                    }
                }
            }
        }
    }

    private func title(for day: Date) -> String {
        let date = day.formatted(.dateTime.weekday(.wide).month(.wide).day())
        if Calendar.current.isDateInToday(day) {
            return String(localized: "Today · \(date)")
        }
        if Calendar.current.isDateInTomorrow(day) {
            return String(localized: "Tomorrow · \(date)")
        }
        return date
    }
}

#Preview {
    NavigationStack {
        AgendaListView(viewModel: AgendaScreen.ViewModel(), onOpen: { _ in })
    }
}
