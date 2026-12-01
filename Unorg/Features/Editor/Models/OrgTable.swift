import Foundation

struct OrgTable: Hashable {
    var rows: [[String]]
    var hasHeader: Bool

    init(rows: [[String]] = [["", ""], ["", ""]], hasHeader: Bool = true) {
        self.rows = rows.isEmpty ? [[""]] : rows
        self.hasHeader = hasHeader
        normalize()
    }

    var columnCount: Int {
        max(rows.map(\.count).max() ?? 0, 1)
    }

    subscript(cell: TableCell) -> String {
        get {
            guard rows.indices.contains(cell.row), rows[cell.row].indices.contains(cell.column) else { return "" }
            return rows[cell.row][cell.column]
        }
        set {
            guard rows.indices.contains(cell.row), rows[cell.row].indices.contains(cell.column) else { return }
            rows[cell.row][cell.column] = newValue
        }
    }

    mutating func insertRow(at index: Int) {
        rows.insert(Array(repeating: "", count: columnCount), at: min(max(index, 0), rows.count))
    }

    mutating func insertColumn(at index: Int) {
        let column = min(max(index, 0), columnCount)
        for row in rows.indices {
            rows[row].insert("", at: column)
        }
    }

    mutating func removeRow(at index: Int) {
        guard rows.count > 1, rows.indices.contains(index) else { return }
        rows.remove(at: index)
    }

    mutating func removeColumn(at index: Int) {
        guard columnCount > 1, index < columnCount else { return }
        for row in rows.indices where rows[row].indices.contains(index) {
            rows[row].remove(at: index)
        }
    }

    private mutating func normalize() {
        let count = columnCount
        for row in rows.indices where rows[row].count < count {
            rows[row] += Array(repeating: "", count: count - rows[row].count)
        }
    }
}
