import SwiftUI

struct TableBlockView: View {
    let block: OrgBlock
    let viewModel: OrgEditorView.ViewModel

    @FocusState private var focusedCell: TableCell?

    private var table: OrgTable {
        block.table ?? OrgTable()
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            Grid(horizontalSpacing: 0, verticalSpacing: 0) {
                ForEach(table.rows.indices, id: \.self) { row in
                    GridRow {
                        ForEach(0..<table.columnCount, id: \.self) { column in
                            cell(TableCell(row: row, column: column))
                        }
                    }
                }
            }
            .clipShape(.rect(cornerRadius: 10))
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(.separator, lineWidth: 1)
            }
        }
        .scrollClipDisabled()
        .onChange(of: focusedCell) { _, cell in
            viewModel.tableCellFocused(cell, in: block.id)
        }
        .onChange(of: viewModel.tableFocusRequest) { _, request in
            if let request, request.blockID == block.id {
                focusedCell = request.cell
            }
        }
        .onChange(of: viewModel.focusedBlockID) { _, id in
            if id != block.id {
                focusedCell = nil
            }
        }
        .onAppear {
            if let request = viewModel.tableFocusRequest, request.blockID == block.id {
                focusedCell = request.cell
            }
        }
    }

    private func cell(_ cell: TableCell) -> some View {
        let isHeader = table.hasHeader && cell.row == 0
        return TextField(
            "",
            text: Binding(
                get: { viewModel.cellText(cell, in: block.id) },
                set: { viewModel.setCellText($0, at: cell, in: block.id) }
            )
        )
        .font(isHeader ? .subheadline.weight(.semibold) : .subheadline)
        .focused($focusedCell, equals: cell)
        .submitLabel(.next)
        .onSubmit { viewModel.advanceTableFocus(from: cell, in: block.id) }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(minWidth: Layout.tableCellMinWidth, alignment: .leading)
        .background {
            if focusedCell == cell {
                Color.accentColor.opacity(0.12)
            } else if isHeader {
                Rectangle().fill(.fill.tertiary)
            }
        }
        .overlay {
            Rectangle().strokeBorder(.separator, lineWidth: 0.5)
        }
        .accessibilityLabel("Row \(cell.row + 1), column \(cell.column + 1)")
    }
}

#Preview {
    TableBlockView(
        block: .table(OrgTable(rows: [["Item", "Qty"], ["Apples", "6"]], hasHeader: true)),
        viewModel: OrgEditorView.ViewModel(fileURL: .temporaryDirectory.appending(path: "Preview.org"))
    )
    .padding()
}
