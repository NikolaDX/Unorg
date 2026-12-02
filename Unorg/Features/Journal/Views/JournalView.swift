import SwiftUI

struct JournalView: View {
    @State private var viewModel: ViewModel
    @FocusState private var isFocused: Bool
    @Environment(\.scenePhase) private var scenePhase

    init(note: DailyNote) {
        _viewModel = State(initialValue: ViewModel(note: note))
    }

    var body: some View {
        AsyncView(isLoading: viewModel.state == .loading) {
            if case .failed(let message) = viewModel.state {
                ContentUnavailableView {
                    Label("Couldn't Open Journal", systemImage: "exclamationmark.triangle")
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
        .navigationTitle("Journal")
        .navigationSubtitle(viewModel.note.title)
        .task { await viewModel.load() }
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
        TextEditor(text: $viewModel.text)
            .font(.body)
            .lineSpacing(4)
            .scrollDismissesKeyboard(.interactively)
            .padding(.horizontal, Layout.editorHorizontalPadding - 5)
            .focused($isFocused)
            .overlay(alignment: .topLeading) {
                if viewModel.text.isEmpty {
                    Text("Write freely. Thoughts, worries, anything on your mind.")
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, Layout.editorHorizontalPadding)
                        .padding(.top, 8)
                        .allowsHitTesting(false)
                }
            }
            .onAppear { isFocused = true }
    }
}

#Preview {
    NavigationStack {
        JournalView(note: DailyNote(date: .now, directory: .temporaryDirectory))
    }
}
