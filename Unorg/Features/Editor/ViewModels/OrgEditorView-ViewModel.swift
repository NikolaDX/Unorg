import SwiftUI
import os

extension OrgEditorView {
    @Observable
    final class ViewModel {
        enum State: Equatable {
            case loading
            case failed(String)
            case loaded
        }

        enum DateField: Hashable {
            case scheduled
            case deadline
            case inline(NSRange)
        }

        struct DateEditing: Identifiable {
            let id = UUID()
            let blockID: UUID
            let field: DateField
        }

        private(set) var document = OrgDocument(blocks: [])
        private(set) var state: State = .loading
        private(set) var focusedBlockID: UUID?
        private(set) var focusedTableCell: TableCell?
        private(set) var selection = NSRange(location: 0, length: 0)
        private(set) var focusRequest: EditorFocusRequest?
        private(set) var tableFocusRequest: TableFocusRequest?
        private(set) var scrollRequest: ScrollRequest?
        private(set) var highlightedBlockID: UUID?
        var dateEditing: DateEditing?
        var tagEditing: TagEditing?
        var isShowingSource = false

        struct TagEditing: Identifiable {
            let id = UUID()
            let blockID: UUID
        }

        struct ScrollRequest: Equatable {
            let blockID: UUID
            let token = UUID()
        }

        private let fileURL: URL
        private let service: OrgDocumentService
        private let index: NotesIndexService
        private let onSave: (OrgDocument) -> Void
        let onOpenTag: (String) -> Void
        private var saveTask: Task<Void, Never>?
        private var focusToRestore: EditorFocusRequest?
        private let logger = Logger(subsystem: "Unorg", category: "Editor")

        init(
            fileURL: URL,
            service: OrgDocumentService = .shared,
            index: NotesIndexService = .shared,
            onSave: @escaping (OrgDocument) -> Void = { _ in },
            onOpenTag: @escaping (String) -> Void = { _ in }
        ) {
            self.fileURL = fileURL
            self.service = service
            self.index = index
            self.onSave = onSave
            self.onOpenTag = onOpenTag
        }

        // MARK: - Derived state

        var isEditing: Bool {
            focusedBlockID != nil
        }

        var focusedBlock: OrgBlock? {
            focusedBlockID.flatMap(block)
        }

        var context: EditorContext {
            guard let block = focusedBlock else { return .none }
            switch block.kind {
            case .table:
                return .table
            case .paragraph:
                return .paragraph(isInDate: timestampRange(in: block.text, containing: selection) != nil)
            case .heading:
                if let todo = block.todo {
                    return .todo(todo)
                }
                return .heading(level: block.level)
            }
        }

        var source: String {
            service.source(of: document)
        }

        var todoItems: [OrgTodoItem] {
            document.todoItems
        }

        func block(_ id: UUID) -> OrgBlock? {
            document.blocks.first { $0.id == id }
        }

        // MARK: - Loading & saving

        func load() async {
            state = .loading
            do {
                document = try await service.load(from: fileURL)
                state = .loaded
                if document.assignMissingTodoIDs() {
                    scheduleSave()
                }
            } catch {
                logger.error("Loading failed: \(error.localizedDescription)")
                state = .failed(error.localizedDescription)
            }
        }

        func saveNow() async {
            guard let saveTask else { return }
            saveTask.cancel()
            self.saveTask = nil
            await save()
        }

        private func scheduleSave() {
            saveTask?.cancel()
            saveTask = Task {
                try? await Task.sleep(for: .milliseconds(600))
                guard !Task.isCancelled else { return }
                saveTask = nil
                await save()
            }
        }

        private func save() async {
            guard state == .loaded else { return }
            do {
                try await service.save(document, to: fileURL)
                onSave(document)
            } catch {
                logger.error("Saving failed: \(error.localizedDescription)")
            }
        }

        // MARK: - Text events

        func handle(_ event: OrgTextEvent, in blockID: UUID) {
            switch event {
            case .changed(let text):
                updateBlock(blockID) { $0.text = text }
            case .returned(let range):
                splitBlock(blockID, replacing: range)
            case .deletedAtStart:
                deleteBackward(from: blockID)
            case .began:
                focusedBlockID = blockID
                focusedTableCell = nil
            case .ended:
                if focusedBlockID == blockID {
                    focusedBlockID = nil
                }
            case .selectionChanged(let range):
                if focusedBlockID == blockID {
                    selection = range
                }
            }
        }

        private func splitBlock(_ id: UUID, replacing range: NSRange) {
            guard let index = index(of: id) else { return }
            let block = document.blocks[index]
            let text = (block.text as NSString).replacingCharacters(in: range, with: "") as NSString
            let offset = min(range.location, text.length)

            if block.isTodo, text.length == 0 {
                document.blocks[index].convertToParagraph()
                requestFocus(id, offset: 0)
                scheduleSave()
                return
            }

            var newBlock: OrgBlock = block.isTodo
                ? .heading(level: block.level, todo: .todo)
                : .paragraph()

            if offset == 0, text.length > 0 {
                document.blocks.insert(newBlock, at: index)
                document.blocks[index + 1].text = text as String
                requestFocus(id, offset: 0)
            } else {
                newBlock.text = text.substring(from: offset)
                document.blocks[index].text = text.substring(to: offset)
                document.blocks.insert(newBlock, at: index + 1)
                requestFocus(newBlock.id, offset: 0)
            }
            scheduleSave()
        }

        private func deleteBackward(from id: UUID) {
            guard let index = index(of: id) else { return }
            let block = document.blocks[index]

            if block.kind == .heading {
                document.blocks[index].convertToParagraph()
                requestFocus(id, offset: 0)
                scheduleSave()
                return
            }

            guard index > 0 else { return }
            let previous = document.blocks[index - 1]

            if previous.kind == .table {
                if block.text.isEmpty {
                    document.blocks.remove(at: index)
                    let rows = previous.table?.rows.count ?? 1
                    let columns = previous.table?.columnCount ?? 1
                    focusTable(previous.id, cell: TableCell(row: rows - 1, column: columns - 1))
                    scheduleSave()
                }
                return
            }

            let joinOffset = (previous.text as NSString).length
            document.blocks[index - 1].text += block.text
            document.blocks.remove(at: index)
            requestFocus(previous.id, offset: joinOffset)
            scheduleSave()
        }

        func focusEnd() {
            if let last = document.blocks.last, last.kind == .paragraph {
                requestFocus(last.id, offset: (last.text as NSString).length)
            } else {
                let paragraph = OrgBlock.paragraph()
                document.blocks.append(paragraph)
                requestFocus(paragraph.id, offset: 0)
                scheduleSave()
            }
        }

        func endEditing() {
            focusedBlockID = nil
            focusedTableCell = nil
        }

        // MARK: - Headings & TODOs

        func setHeading(level: Int?) {
            guard let id = focusedBlockID, let index = index(of: id) else { return }
            if let level {
                document.blocks[index].kind = .heading
                document.blocks[index].level = level
            } else {
                document.blocks[index].convertToParagraph()
            }
            scheduleSave()
        }

        func toggleTodoForFocusedBlock() {
            guard let id = focusedBlockID, let index = index(of: id) else { return }
            if document.blocks[index].isTodo {
                document.blocks[index].convertToParagraph()
            } else {
                setTodo(.todo, at: index)
            }
            scheduleSave()
        }

        func toggleDone(_ id: UUID) {
            guard let index = index(of: id), let todo = document.blocks[index].todo else { return }
            setTodo(todo.isDone ? .todo : .done, at: index)
            scheduleSave()
        }

        func setTodo(_ keyword: OrgTodoKeyword, for id: UUID) {
            guard let index = index(of: id) else { return }
            setTodo(keyword, at: index)
            scheduleSave()
        }

        private func setTodo(_ keyword: OrgTodoKeyword, at index: Int) {
            var block = document.blocks[index]
            let wasDone = block.todo?.isDone ?? false

            if block.kind != .heading {
                block.kind = .heading
                block.level = suggestedTodoLevel(before: index)
            }
            block.todo = keyword
            if block.orgID == nil {
                block.orgID = UUID().uuidString
            }
            
            if keyword.isDone, !wasDone {
                block.closed = OrgTimestamp(date: .now, includesTime: true, isActive: false)
            } else if !keyword.isDone {
                block.closed = nil
            }
            document.blocks[index] = block
        }

        private func suggestedTodoLevel(before index: Int) -> Int {
            guard let heading = document.blocks[..<index].last(where: { $0.kind == .heading }) else { return 1 }
            return heading.isTodo ? heading.level : heading.level + 1
        }

        func shiftLevel(by delta: Int) {
            guard let id = focusedBlockID else { return }
            updateBlock(id) { block in
                guard block.kind == .heading else { return }
                block.level = min(max(block.level + delta, 1), 8)
            }
        }

        // MARK: - Dates

        func editDate(_ field: DateField, for blockID: UUID) {
            rememberFocusForSheet()
            dateEditing = DateEditing(blockID: blockID, field: field)
        }

        private func rememberFocusForSheet() {
            if let focusedBlockID, focusedTableCell == nil {
                focusToRestore = EditorFocusRequest(blockID: focusedBlockID, offset: selection.location)
            } else {
                focusToRestore = nil
            }
        }

        func editScheduledForFocusedBlock() {
            guard let id = focusedBlockID else { return }
            editDate(.scheduled, for: id)
        }

        func editDeadlineForFocusedBlock() {
            guard let id = focusedBlockID else { return }
            editDate(.deadline, for: id)
        }

        func editInlineDateForFocusedBlock() {
            guard let block = focusedBlock else { return }
            let range = timestampRange(in: block.text, containing: selection) ?? selection
            editDate(.inline(range), for: block.id)
        }

        func timestamp(for editing: DateEditing) -> OrgTimestamp? {
            guard let block = block(editing.blockID) else { return nil }
            switch editing.field {
            case .scheduled: return block.scheduled
            case .deadline: return block.deadline
            case .inline(let range):
                guard range.length > 0, NSMaxRange(range) <= (block.text as NSString).length else { return nil }
                return OrgTimestamp(orgString: (block.text as NSString).substring(with: range))
            }
        }

        func applyDate(_ timestamp: OrgTimestamp?, for editing: DateEditing) {
            switch editing.field {
            case .scheduled:
                updateBlock(editing.blockID) { $0.scheduled = timestamp }
            case .deadline:
                updateBlock(editing.blockID) { $0.deadline = timestamp }
            case .inline(let range):
                applyInlineDate(timestamp, replacing: range, in: editing.blockID)
            }
        }

        func restoreFocusAfterSheet() {
            guard let request = focusToRestore, block(request.blockID) != nil else { return }
            focusToRestore = nil
            requestFocus(request.blockID, offset: request.offset)
        }

        private func applyInlineDate(_ timestamp: OrgTimestamp?, replacing range: NSRange, in blockID: UUID) {
            guard let block = block(blockID) else { return }
            let text = block.text as NSString
            guard NSMaxRange(range) <= text.length else { return }

            var replacement = timestamp?.orgString ?? ""
            if range.length == 0, !replacement.isEmpty {
                if range.location > 0, !text.substring(with: NSRange(location: range.location - 1, length: 1)).hasSuffix(" ") {
                    replacement = " " + replacement
                }
                if range.location < text.length, !text.substring(with: NSRange(location: range.location, length: 1)).hasPrefix(" ") {
                    replacement += " "
                }
            }

            updateBlock(blockID) { $0.text = text.replacingCharacters(in: range, with: replacement) }
            focusToRestore = EditorFocusRequest(
                blockID: blockID,
                offset: range.location + (replacement as NSString).length
            )
        }

        private func timestampRange(in text: String, containing selection: NSRange) -> NSRange? {
            OrgTimestamp.ranges(in: text).first { range in
                selection.location >= range.location && selection.location <= NSMaxRange(range)
            }
        }

        // MARK: - Tags

        var allTags: [String] {
            index.tags.map(\.name)
        }

        func editTags(for blockID: UUID) {
            rememberFocusForSheet()
            tagEditing = TagEditing(blockID: blockID)
        }

        func editTagsForFocusedBlock() {
            guard let id = focusedBlockID else { return }
            editTags(for: id)
        }

        func addTag(_ raw: String, to blockID: UUID) {
            guard let tag = OrgTag.normalize(raw) else { return }
            updateBlock(blockID) { block in
                guard block.kind == .heading else { return }
                block.tags = OrgTag.merged(block.tags, [tag])
            }
        }

        func removeTag(_ tag: String, from blockID: UUID) {
            updateBlock(blockID) { block in
                block.tags.removeAll { $0.caseInsensitiveCompare(tag) == .orderedSame }
            }
        }

        // MARK: - Jumping to a heading

        func revealHeading(at headingIndex: Int?) {
            guard state == .loaded, let headingIndex else { return }
            let headings = document.blocks.filter { $0.kind == .heading }
            guard headings.indices.contains(headingIndex) else { return }
            let id = headings[headingIndex].id
            scrollRequest = ScrollRequest(blockID: id)
            highlightedBlockID = id
            Task {
                try? await Task.sleep(for: .seconds(1.5))
                if highlightedBlockID == id {
                    highlightedBlockID = nil
                }
            }
        }

        // MARK: - Tables

        func insertTable() {
            guard let id = focusedBlockID, let index = index(of: id) else { return }
            let table = OrgBlock.table()

            let insertIndex: Int
            if document.blocks[index].kind == .paragraph, document.blocks[index].text.isEmpty {
                document.blocks[index] = table
                insertIndex = index
            } else {
                insertIndex = index + 1
                document.blocks.insert(table, at: insertIndex)
            }
            if insertIndex + 1 >= document.blocks.count || document.blocks[insertIndex + 1].kind != .paragraph {
                document.blocks.insert(.paragraph(), at: insertIndex + 1)
            }
            focusTable(table.id, cell: TableCell(row: 0, column: 0))
            scheduleSave()
        }

        func cellText(_ cell: TableCell, in blockID: UUID) -> String {
            block(blockID)?.table?[cell] ?? ""
        }

        func setCellText(_ text: String, at cell: TableCell, in blockID: UUID) {
            let sanitized = text.replacingOccurrences(of: "|", with: "")
            updateBlock(blockID) { $0.table?[cell] = sanitized }
        }

        func tableCellFocused(_ cell: TableCell?, in blockID: UUID) {
            if let cell {
                focusedBlockID = blockID
                focusedTableCell = cell
            } else if focusedBlockID == blockID {
                focusedBlockID = nil
                focusedTableCell = nil
            }
        }

        func advanceTableFocus(from cell: TableCell, in blockID: UUID) {
            guard let table = block(blockID)?.table else { return }
            if cell.column + 1 < table.columnCount {
                focusTable(blockID, cell: TableCell(row: cell.row, column: cell.column + 1))
            } else if cell.row + 1 < table.rows.count {
                focusTable(blockID, cell: TableCell(row: cell.row + 1, column: 0))
            } else {
                updateBlock(blockID) { $0.table?.insertRow(at: cell.row + 1) }
                focusTable(blockID, cell: TableCell(row: cell.row + 1, column: 0))
            }
        }

        var focusedTableHasHeader: Bool {
            focusedBlock?.table?.hasHeader ?? false
        }

        func addTableRow() {
            editFocusedTable { table, cell in
                table.insertRow(at: cell.row + 1)
                return TableCell(row: cell.row + 1, column: cell.column)
            }
        }

        func addTableColumn() {
            editFocusedTable { table, cell in
                table.insertColumn(at: cell.column + 1)
                return TableCell(row: cell.row, column: cell.column + 1)
            }
        }

        func deleteTableRow() {
            editFocusedTable { table, cell in
                table.removeRow(at: cell.row)
                return TableCell(row: min(cell.row, table.rows.count - 1), column: cell.column)
            }
        }

        func deleteTableColumn() {
            editFocusedTable { table, cell in
                table.removeColumn(at: cell.column)
                return TableCell(row: cell.row, column: min(cell.column, table.columnCount - 1))
            }
        }

        func toggleTableHeader() {
            editFocusedTable { table, cell in
                table.hasHeader.toggle()
                return cell
            }
        }

        func deleteTable() {
            guard let id = focusedBlockID, let index = index(of: id), document.blocks[index].kind == .table else { return }
            document.blocks.remove(at: index)
            if document.blocks.isEmpty {
                document.blocks.append(.paragraph())
            }
            let previous = document.blocks[max(index - 1, 0)]
            if previous.kind == .table {
                endEditing()
            } else {
                requestFocus(previous.id, offset: (previous.text as NSString).length)
            }
            scheduleSave()
        }

        private func editFocusedTable(_ change: (inout OrgTable, TableCell) -> TableCell) {
            guard let id = focusedBlockID,
                  let index = index(of: id),
                  var table = document.blocks[index].table else { return }
            let cell = focusedTableCell ?? TableCell(row: table.rows.count - 1, column: table.columnCount - 1)
            let nextCell = change(&table, cell)
            document.blocks[index].table = table
            focusTable(id, cell: nextCell)
            scheduleSave()
        }

        // MARK: - Helpers

        private func index(of id: UUID) -> Int? {
            document.blocks.firstIndex { $0.id == id }
        }

        private func updateBlock(_ id: UUID, _ change: (inout OrgBlock) -> Void) {
            guard let index = index(of: id) else { return }
            change(&document.blocks[index])
            scheduleSave()
        }

        private func requestFocus(_ id: UUID, offset: Int) {
            focusedBlockID = id
            focusedTableCell = nil
            selection = NSRange(location: offset, length: 0)
            focusRequest = EditorFocusRequest(blockID: id, offset: offset)
        }

        private func focusTable(_ id: UUID, cell: TableCell) {
            focusedBlockID = id
            focusedTableCell = cell
            tableFocusRequest = TableFocusRequest(blockID: id, cell: cell)
        }
    }
}
