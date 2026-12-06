import SwiftUI

struct NotesScreen: View {
    @State private var viewModel = ViewModel()
    @State private var preferredColumn = NavigationSplitViewColumn.detail
    @State private var columnVisibility = NavigationSplitViewVisibility.automatic
    @State private var journalNote: DailyNote?
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility, preferredCompactColumn: $preferredColumn) {
            sidebar
        } detail: {
            switch viewModel.detail {
            case .tasks:
                TasksScreen(onOpen: { viewModel.open($0) })
            case .agenda:
                AgendaScreen(onOpen: { viewModel.open($0) })
            case .note:
                noteDetail
            }
        }
        .onChange(of: viewModel.selection?.noteID) {
            journalNote = nil
        }
        .task { await viewModel.load() }
        .task {
            for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                await viewModel.refreshForToday()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await viewModel.refreshForToday() }
            }
        }
    }

    @ViewBuilder
    private var noteDetail: some View {
        if let note = viewModel.selectedNote {
            NavigationStack {
                OrgEditorView(
                    title: note.title,
                    subtitle: note.weekday,
                    fileURL: note.fileURL,
                    headingIndex: viewModel.selection?.headingIndex,
                    onSave: { viewModel.noteDidSave($0, noteID: note.id) },
                    onOpenTag: { tag in
                        viewModel.showTag(tag)
                        preferredColumn = .sidebar
                        columnVisibility = .all
                    }
                )
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Journal", systemImage: "book") {
                            Task {
                                if await JournalAuthenticator.shared.authenticate() {
                                    journalNote = note
                                }
                            }
                        }
                    }
                }
                .navigationDestination(item: $journalNote) { note in
                    JournalView(note: note)
                }
            }
            .id(note.id)
        } else {
            ContentUnavailableView("No Note Selected", systemImage: "note.text")
        }
    }

    private var sidebar: some View {
        AsyncView(isLoading: viewModel.state == .loading) {
            if case .failed(let message) = viewModel.state {
                ContentUnavailableView {
                    Label("Couldn't Load Notes", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(message)
                } actions: {
                    Button("Try Again") {
                        Task { await viewModel.load() }
                    }
                }
            } else {
                List(selection: $viewModel.selection) {
                    if viewModel.isSearching {
                        searchResults
                    } else {
                        browseContent
                    }
                }
                .searchable(
                    text: $viewModel.searchText,
                    tokens: $viewModel.searchTags,
                    placement: .sidebar,
                    prompt: "Search notes and tags"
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
                    if viewModel.isSearching, viewModel.searchResults.isEmpty, viewModel.matchingTags.isEmpty {
                        ContentUnavailableView.search(text: viewModel.searchText)
                    }
                }
                .onChange(of: viewModel.isSearching) { _, isSearching in
                    if !isSearching {
                        viewModel.searchDidEnd()
                    }
                }
            }
        }
        .navigationTitle("Unorg")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Agenda", systemImage: "calendar") {
                    viewModel.show(.agenda)
                    preferredColumn = .detail
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Button("Tasks", systemImage: "checklist") {
                    viewModel.show(.tasks)
                    preferredColumn = .detail
                }
            }
        }
    }

    // MARK: - Browsing

    @ViewBuilder
    private var browseContent: some View {
        if !viewModel.tags.isEmpty {
            Section("Tags", isExpanded: $viewModel.showsTags) {
                TagCloud(tags: viewModel.tags) { viewModel.showTag($0) }
            }
        }

        ForEach(viewModel.sections) { section in
            Section(section.title) {
                ForEach(section.notes) { note in
                    NoteRow(note: note)
                        .tag(SidebarItem.note(note.id))
                }
            }
        }
    }

    // MARK: - Searching

    @ViewBuilder
    private var searchResults: some View {
        let results = viewModel.searchResults

        if !viewModel.matchingTags.isEmpty {
            Section("Tags") {
                TagCloud(tags: viewModel.matchingTags) { viewModel.addSearchTag($0) }
            }
        }

        ForEach(results.notes) { group in
            Section(viewModel.note(for: group.noteID)?.title ?? group.noteID) {
                ForEach(group.sections) { section in
                    SearchResultRow(section: section, query: viewModel.searchText)
                        .tag(item(for: section))
                }
            }
        }

        if !results.completed.isEmpty {
            Section(isExpanded: $viewModel.showsCompleted) {
                ForEach(results.completed) { section in
                    SearchResultRow(
                        section: section,
                        query: viewModel.searchText,
                        dateTitle: viewModel.note(for: section.noteID)?.title
                    )
                    .tag(item(for: section))
                }
            } header: {
                Text("Completed (\(results.completed.count))")
            }
        }
    }

    private func item(for section: NotesIndexService.Section) -> SidebarItem {
        guard let headingIndex = section.headingIndex else { return .note(section.noteID) }
        return .section(noteID: section.noteID, headingIndex: headingIndex)
    }
}

#Preview {
    NotesScreen()
}
