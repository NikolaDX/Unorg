import SwiftUI

struct TasksScreen: View {
    let onOpen: (NotesIndexService.Section) -> Void

    @State private var viewModel = ViewModel()

    init(onOpen: @escaping (NotesIndexService.Section) -> Void = { _ in }) {
        self.onOpen = onOpen
    }

    var body: some View {
        let openTasks = viewModel.openTasks
        let doneTasks = viewModel.doneTasks

        List {
            if !viewModel.isFiltering, !viewModel.tags.isEmpty {
                Section("Tags", isExpanded: $viewModel.showsTags) {
                    TagCloud(tags: viewModel.tags) { viewModel.showTag($0) }
                }
            }

            if !viewModel.matchingTags.isEmpty {
                Section("Tags") {
                    TagCloud(tags: viewModel.matchingTags) { viewModel.addSearchTag($0) }
                }
            }

            if !openTasks.isEmpty {
                Section("Open") {
                    ForEach(openTasks) { section in
                        row(for: section)
                    }
                }
            }

            if !doneTasks.isEmpty {
                Section(isExpanded: $viewModel.showsCompleted) {
                    ForEach(doneTasks) { section in
                        row(for: section)
                    }
                } header: {
                    Text("Done (\(doneTasks.count))")
                }
            }
        }
        .listStyle(.sidebar)
        .animation(.default, value: openTasks)
        .animation(.default, value: doneTasks)
        .searchable(
            text: $viewModel.searchText,
            tokens: $viewModel.searchTags,
            prompt: "Search tasks and tags"
        ) { token in
            Text(verbatim: "#\(token.name)")
        }
        .searchSuggestions {
            ForEach(viewModel.matchingTags.prefix(5)) { tag in
                Label {
                    Text(verbatim: "#\(tag.name)")
                } icon: {
                    Image(systemName: "number")
                        .foregroundStyle(TagColor.color(for: tag.name))
                }
                .searchCompletion(TagToken(name: tag.name))
            }
        }
        .overlay {
            if openTasks.isEmpty, doneTasks.isEmpty, viewModel.matchingTags.isEmpty {
                if viewModel.isFiltering {
                    ContentUnavailableView.search(text: viewModel.searchText)
                } else {
                    ContentUnavailableView(
                        "No Tasks",
                        systemImage: "checklist",
                        description: Text("Todos from all your notes appear here.")
                    )
                }
            }
        }
        .navigationTitle("Tasks")
    }

    private func row(for section: NotesIndexService.Section) -> some View {
        TaskRow(
            section: section,
            dateTitle: viewModel.note(for: section.noteID)?.title,
            onToggle: { viewModel.toggle(section) },
            onSelect: { viewModel.setTodo($0, for: section) },
            onOpen: { onOpen(section) }
        )
    }
}

#Preview {
    NavigationStack {
        TasksScreen()
    }
}
