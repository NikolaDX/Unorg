import Foundation

enum OrgTag {
    static func normalize(_ raw: String) -> String? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        while text.hasPrefix("#") {
            text.removeFirst()
        }
        let mapped = text.lowercased().map { $0.isWhitespace || $0 == "-" ? "_" : $0 }
        let tag = String(mapped.filter { $0.isLetter || $0.isNumber || "_@#%".contains($0) })
        return tag.isEmpty ? nil : tag
    }

    static func merged(_ lists: [String]...) -> [String] {
        var seen = Set<String>()
        return lists.joined().filter { seen.insert($0.lowercased()).inserted }
    }
}
