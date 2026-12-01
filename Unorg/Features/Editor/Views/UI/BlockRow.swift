import SwiftUI

struct BlockRow: View {
    let block: OrgBlock
    let viewModel: OrgEditorView.ViewModel

    var body: some View {
        switch block.kind {
        case .table:
            TableBlockView(block: block, viewModel: viewModel)
                .padding(.vertical, 4)
        case .heading, .paragraph:
            textRow
        }
    }

    private var textRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: Layout.todoCheckboxSpacing) {
                if let todo = block.todo {
                    TodoCheckbox(
                        keyword: todo,
                        onToggle: { viewModel.toggleDone(block.id) },
                        onSelect: { viewModel.setTodo($0, for: block.id) }
                    )
                }

                OrgTextView(
                    text: block.text,
                    style: style,
                    focusRequest: viewModel.focusRequest?.blockID == block.id ? viewModel.focusRequest : nil,
                    resignsFocus: viewModel.focusedBlockID == nil,
                    onEvent: { viewModel.handle($0, in: block.id) }
                )
                .overlay(alignment: .topLeading) {
                    if block.text.isEmpty, let placeholder {
                        Text(placeholder)
                            .font(placeholderFont)
                            .foregroundStyle(.tertiary)
                            .allowsHitTesting(false)
                    }
                }
            }

            if showsMetadata {
                FlowLayout() {
                    ForEach(block.tags, id: \.self) { tag in
                        tagMenu(tag)
                    }
                    if showsAddTag {
                        AddTagChip(isCompact: !block.tags.isEmpty) {
                            viewModel.editTags(for: block.id)
                        }
                    }
                    PlanningChips(
                        block: block,
                        onEditScheduled: { viewModel.editDate(.scheduled, for: block.id) },
                        onEditDeadline: { viewModel.editDate(.deadline, for: block.id) }
                    )
                }
                .padding(.leading, block.isTodo ? Layout.todoCheckboxWidth + Layout.todoCheckboxSpacing : 0)
            }
        }
        .padding(.leading, indent)
        .padding(.top, block.kind == .heading && !block.isTodo ? Layout.headingTopSpacing : 0)
        .background {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.accentColor.opacity(viewModel.highlightedBlockID == block.id ? 0.15 : 0))
                .padding(-6)
        }
        .animation(.snappy, value: block.todo)
        .animation(.easeInOut(duration: 0.4), value: viewModel.highlightedBlockID == block.id)
    }

    private var isFocused: Bool {
        viewModel.focusedBlockID == block.id
    }

    private var showsAddTag: Bool {
        guard block.kind == .heading else { return false }
        if block.tags.isEmpty {
            return !block.isTodo || isFocused
        }
        return isFocused
    }

    private var showsMetadata: Bool {
        block.kind == .heading && (block.hasPlanning || !block.tags.isEmpty || showsAddTag)
    }

    private func tagMenu(_ tag: String) -> some View {
        Menu {
            Button("Show All #\(tag)", systemImage: "magnifyingglass") {
                viewModel.onOpenTag(tag)
            }
            Button("Edit Tags", systemImage: "number") {
                viewModel.editTags(for: block.id)
            }
            Button("Remove #\(tag)", systemImage: "minus.circle", role: .destructive) {
                viewModel.removeTag(tag, from: block.id)
            }
        } label: {
            TagChip(name: tag)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .accessibilityLabel("Tag \(tag)")
    }

    private var style: OrgTextStyle {
        if let todo = block.todo {
            return .todo(isDone: todo.isDone)
        }
        return block.kind == .heading ? .heading(level: block.level) : .body
    }

    private var indent: CGFloat {
        guard block.isTodo else { return 0 }
        return CGFloat(max(block.level - 1, 0)) * Layout.indentPerLevel
    }

    private var placeholder: LocalizedStringKey? {
        if block.isTodo { return "To-do" }
        if block.kind == .heading { return "Heading" }
        if viewModel.focusedBlockID == block.id { return "Write something…" }
        return nil
    }

    private var placeholderFont: Font {
        switch style {
        case .body, .todo: .body
        case .heading(level: 1): .title2.bold()
        case .heading(level: 2): .title3.weight(.semibold)
        case .heading: .headline
        }
    }
}

#Preview {
    let viewModel = OrgEditorView.ViewModel(fileURL: .temporaryDirectory.appending(path: "Preview.org"))
    VStack(alignment: .leading) {
        BlockRow(block: .heading(level: 1, text: "Projects"), viewModel: viewModel)
        BlockRow(block: .heading(level: 2, text: "Write the editor", todo: .todo), viewModel: viewModel)
        BlockRow(block: .paragraph("Some notes"), viewModel: viewModel)
    }
    .padding()
}
