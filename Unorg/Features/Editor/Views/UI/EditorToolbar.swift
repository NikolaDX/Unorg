import SwiftUI

struct EditorToolbar: View {
    let viewModel: OrgEditorView.ViewModel

    @Namespace private var glassNamespace

    var body: some View {
        GlassEffectContainer(spacing: 12) {
            HStack(spacing: 12) {
                HStack(spacing: 0) {
                    tools
                }
                .padding(.horizontal, 4)
                .glassEffect(.regular.interactive(), in: .capsule)
                .glassEffectID("tools", in: glassNamespace)

                Spacer(minLength: 0)

                ToolbarIconButton("Hide Keyboard", systemImage: "keyboard.chevron.compact.down") {
                    viewModel.endEditing()
                }
                .glassEffect(.regular.interactive(), in: .circle)
                .glassEffectID("dismiss", in: glassNamespace)
            }
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
        .animation(.smooth(duration: 0.25), value: viewModel.context)
    }

    @ViewBuilder
    private var tools: some View {
        switch viewModel.context {
        case .none:
            EmptyView()

        case .paragraph(let isInDate):
            styleMenu(currentLevel: nil)
            ToolbarIconButton("Make To-Do", systemImage: "checklist") {
                viewModel.toggleTodoForFocusedBlock()
            }
            ToolbarIconButton(
                isInDate ? "Edit Date" : "Insert Date",
                systemImage: isInDate ? "calendar" : "calendar.badge.plus"
            ) {
                viewModel.editInlineDateForFocusedBlock()
            }
            ToolbarIconButton("Insert Table", systemImage: "tablecells") {
                viewModel.insertTable()
            }

        case .heading(let level):
            styleMenu(currentLevel: level)
            outlineButtons
            planningButtons
            tagButton

        case .todo(let keyword):
            todoStateMenu(keyword)
            outlineButtons
            planningButtons
            tagButton

        case .table:
            Menu {
                Button("Add Row Below", systemImage: "arrow.down.to.line") { viewModel.addTableRow() }
                Button("Add Column Right", systemImage: "arrow.right.to.line") { viewModel.addTableColumn() }
            } label: {
                ToolbarIcon(systemImage: "plus")
            }
            .accessibilityLabel("Add Row or Column")

            Menu {
                Button("Delete Row", systemImage: "minus.rectangle", role: .destructive) { viewModel.deleteTableRow() }
                Button("Delete Column", systemImage: "minus.rectangle.portrait", role: .destructive) { viewModel.deleteTableColumn() }
                Divider()
                Button("Delete Table", systemImage: "trash", role: .destructive) { viewModel.deleteTable() }
            } label: {
                ToolbarIcon(systemImage: "minus")
            }
            .accessibilityLabel("Delete Row, Column or Table")

            ToolbarIconButton(
                "Header Row",
                systemImage: "rectangle.topthird.inset.filled",
                isSelected: viewModel.focusedTableHasHeader
            ) {
                viewModel.toggleTableHeader()
            }
        }
    }

    private var outlineButtons: some View {
        Group {
            ToolbarIconButton("Promote", systemImage: "decrease.indent") {
                viewModel.shiftLevel(by: -1)
            }
            ToolbarIconButton("Demote", systemImage: "increase.indent") {
                viewModel.shiftLevel(by: 1)
            }
        }
    }

    private var planningButtons: some View {
        Group {
            ToolbarIconButton(
                "Schedule",
                systemImage: "calendar",
                isSelected: viewModel.focusedBlock?.scheduled != nil
            ) {
                viewModel.editScheduledForFocusedBlock()
            }
            ToolbarIconButton(
                "Deadline",
                systemImage: "flag",
                isSelected: viewModel.focusedBlock?.deadline != nil
            ) {
                viewModel.editDeadlineForFocusedBlock()
            }
        }
    }

    private var tagButton: some View {
        ToolbarIconButton(
            "Tags",
            systemImage: "number",
            isSelected: !(viewModel.focusedBlock?.tags.isEmpty ?? true)
        ) {
            viewModel.editTagsForFocusedBlock()
        }
    }

    private func styleMenu(currentLevel: Int?) -> some View {
        Menu {
            Picker("Style", selection: Binding(get: { currentLevel }, set: { viewModel.setHeading(level: $0) })) {
                Text("Body").tag(Int?.none)
                Text("Heading").tag(Int?.some(1))
                Text("Subheading").tag(Int?.some(2))
                Text("Section").tag(Int?.some(3))
            }
            if currentLevel != nil {
                Divider()
                Button("Make To-Do", systemImage: "checklist") {
                    viewModel.toggleTodoForFocusedBlock()
                }
            }
        } label: {
            ToolbarIcon(systemImage: "textformat.size")
        }
        .accessibilityLabel("Text Style")
    }

    private func todoStateMenu(_ keyword: OrgTodoKeyword) -> some View {
        Menu {
            Picker("State", selection: Binding(get: { keyword }, set: { viewModel.setTodo($0, for: viewModel.focusedBlockID ?? UUID()) })) {
                ForEach(OrgTodoKeyword.allCases) { keyword in
                    Label {
                        Text(keyword.title)
                    } icon: {
                        Image(systemName: keyword.systemImage)
                    }
                    .tag(keyword)
                }
            }
            Divider()
            Button("Remove To-Do", systemImage: "checklist.unchecked") {
                viewModel.toggleTodoForFocusedBlock()
            }
        } label: {
            ToolbarIcon(systemImage: keyword.systemImage)
                .foregroundStyle(keyword.tint)
        }
        .accessibilityLabel("To-Do State: \(Text(keyword.title))")
    }
}

private struct ToolbarIcon: View {
    let systemImage: String
    var isSelected = false

    var body: some View {
        Image(systemName: systemImage)
            .font(.body.weight(.medium))
            .symbolVariant(isSelected ? .fill : .none)
            .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
            .frame(width: Layout.toolbarButtonSize, height: Layout.toolbarButtonSize)
            .contentShape(.rect)
    }
}

private struct ToolbarIconButton: View {
    let title: LocalizedStringKey
    let systemImage: String
    var isSelected = false
    let action: () -> Void

    init(_ title: LocalizedStringKey, systemImage: String, isSelected: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.isSelected = isSelected
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            ToolbarIcon(systemImage: systemImage, isSelected: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    VStack {
        Spacer()
        EditorToolbar(viewModel: OrgEditorView.ViewModel(fileURL: .temporaryDirectory.appending(path: "Preview.org")))
    }
    .background(.blue.gradient)
}
