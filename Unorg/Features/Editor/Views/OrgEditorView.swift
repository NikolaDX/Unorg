import SwiftUI

struct OrgEditorView: View {
    let title: String
    let subtitle: String?
    let headingIndex: Int?

    @State private var viewModel: ViewModel
    @State private var viewportHeight: CGFloat = 0
    @Environment(\.scenePhase) private var scenePhase

    init(
        title: String,
        subtitle: String? = nil,
        fileURL: URL,
        headingIndex: Int? = nil,
        onSave: @escaping (OrgDocument) -> Void = { _ in },
        onOpenTag: @escaping (String) -> Void = { _ in }
    ) {
        self.title = title
        self.subtitle = subtitle
        self.headingIndex = headingIndex
        _viewModel = State(initialValue: ViewModel(fileURL: fileURL, onSave: onSave, onOpenTag: onOpenTag))
    }

    var body: some View {
        AsyncView(isLoading: viewModel.state == .loading) {
            if case .failed(let message) = viewModel.state {
                ContentUnavailableView {
                    Label("Couldn't Open Notes", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(message)
                } actions: {
                    Button("Try Again") {
                        Task { await viewModel.load() }
                    }
                }
            } else {
                editor
            }
        }
        .navigationTitle(title)
        .navigationSubtitle(subtitle ?? "")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Org Source", systemImage: "chevron.left.forwardslash.chevron.right") {
                    viewModel.isShowingSource = true
                }
            }
        }
        .sheet(item: $viewModel.dateEditing, onDismiss: viewModel.restoreFocusAfterSheet) { editing in
            TimestampEditorSheet(
                title: title(for: editing.field),
                timestamp: viewModel.timestamp(for: editing),
                onSave: { viewModel.applyDate($0, for: editing) },
                onRemove: { viewModel.applyDate(nil, for: editing) }
            )
        }
        .sheet(item: $viewModel.tagEditing, onDismiss: viewModel.restoreFocusAfterSheet) { editing in
            TagEditorSheet(
                tags: viewModel.block(editing.blockID)?.tags ?? [],
                suggestions: viewModel.allTags,
                onAdd: { viewModel.addTag($0, to: editing.blockID) },
                onRemove: { viewModel.removeTag($0, from: editing.blockID) }
            )
        }
        .sheet(isPresented: $viewModel.isShowingSource) {
            OrgSourceView(source: viewModel.source)
        }
        .task { await viewModel.load() }
        .onChange(of: viewModel.state) { _, state in
            if state == .loaded {
                viewModel.revealHeading(at: headingIndex)
            }
        }
        .onChange(of: headingIndex) { _, index in
            viewModel.revealHeading(at: index)
        }
        .onDisappear {
            Task { await viewModel.saveNow() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                Task { await viewModel.saveNow() }
            }
        }
    }

    private var editor: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: Layout.blockSpacing) {
                        ForEach(viewModel.document.blocks) { block in
                            BlockRow(block: block, viewModel: viewModel)
                                .id(block.id)
                        }
                    }
                    .padding(.horizontal, Layout.editorHorizontalPadding)
                    .padding(.top, 8)

                    Color.clear
                        .frame(maxWidth: .infinity, minHeight: 240, maxHeight: .infinity)
                        .contentShape(.rect)
                        .onTapGesture { viewModel.focusEnd() }
                        .accessibilityHidden(true)
                }
                .frame(minHeight: viewportHeight)
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { viewportHeight = $0 }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: viewModel.scrollRequest) { _, request in
                guard let request else { return }
                withAnimation(.smooth) {
                    proxy.scrollTo(request.blockID, anchor: .top)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if viewModel.isEditing {
                EditorToolbar(viewModel: viewModel)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.smooth(duration: 0.25), value: viewModel.isEditing)
    }

    private func title(for field: ViewModel.DateField) -> LocalizedStringKey {
        switch field {
        case .scheduled: "Schedule"
        case .deadline: "Deadline"
        case .inline: "Date"
        }
    }
}

#Preview {
    NavigationStack {
        OrgEditorView(
            title: "December 1",
            subtitle: "Tuesday",
            fileURL: URL.temporaryDirectory.appending(path: "Preview.org")
        )
    }
}
