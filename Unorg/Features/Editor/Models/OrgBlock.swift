import Foundation

struct OrgProperty: Hashable {
    var key: String
    var value: String
}

struct OrgBlock: Identifiable, Hashable {
    enum Kind: Hashable {
        case heading
        case paragraph
        case table
    }

    let id: UUID
    var kind: Kind
    var level: Int
    var text: String
    var todo: OrgTodoKeyword?
    var tags: [String]
    var scheduled: OrgTimestamp?
    var deadline: OrgTimestamp?
    var closed: OrgTimestamp?
    var properties: [OrgProperty]
    var table: OrgTable?

    init(
        id: UUID = UUID(),
        kind: Kind,
        level: Int = 0,
        text: String = "",
        todo: OrgTodoKeyword? = nil,
        tags: [String] = [],
        scheduled: OrgTimestamp? = nil,
        deadline: OrgTimestamp? = nil,
        closed: OrgTimestamp? = nil,
        properties: [OrgProperty] = [],
        table: OrgTable? = nil
    ) {
        self.id = id
        self.kind = kind
        self.level = level
        self.text = text
        self.todo = todo
        self.tags = tags
        self.scheduled = scheduled
        self.deadline = deadline
        self.closed = closed
        self.properties = properties
        self.table = table
    }

    static func paragraph(_ text: String = "") -> OrgBlock {
        OrgBlock(kind: .paragraph, text: text)
    }

    static func heading(level: Int, text: String = "", todo: OrgTodoKeyword? = nil) -> OrgBlock {
        var block = OrgBlock(kind: .heading, level: max(level, 1), text: text, todo: todo)
        if todo != nil {
            block.orgID = UUID().uuidString
        }
        return block
    }

    static func table(_ table: OrgTable = OrgTable()) -> OrgBlock {
        OrgBlock(kind: .table, table: table)
    }

    var isTodo: Bool {
        kind == .heading && todo != nil
    }

    var hasPlanning: Bool {
        scheduled != nil || deadline != nil || closed != nil
    }

    var orgID: String? {
        get { property("ID") }
        set { setProperty("ID", to: newValue) }
    }

    func property(_ key: String) -> String? {
        properties.first { $0.key.caseInsensitiveCompare(key) == .orderedSame }?.value
    }

    mutating func setProperty(_ key: String, to value: String?) {
        let index = properties.firstIndex { $0.key.caseInsensitiveCompare(key) == .orderedSame }
        switch (index, value) {
        case let (index?, value?): properties[index].value = value
        case let (index?, nil): properties.remove(at: index)
        case let (nil, value?): properties.append(OrgProperty(key: key, value: value))
        case (nil, nil): break
        }
    }

    var isRepeating: Bool {
        scheduled?.repeater != nil || deadline?.repeater != nil
    }

    mutating func setTodo(_ keyword: OrgTodoKeyword) {
        let wasDone = todo?.isDone ?? false
        if orgID == nil {
            orgID = UUID().uuidString
        }
        if keyword == .done, !wasDone, isRepeating {
            scheduled = scheduled?.repeated()
            deadline = deadline?.repeated()
            setProperty("LAST_REPEAT", to: OrgTimestamp(date: .now, includesTime: true, isActive: false).orgString)
            todo = .todo
            return
        }
        todo = keyword
        if keyword.isDone, !wasDone {
            closed = OrgTimestamp(date: .now, includesTime: true, isActive: false)
        } else if !keyword.isDone {
            closed = nil
        }
    }

    mutating func convertToParagraph() {
        kind = .paragraph
        level = 0
        todo = nil
        tags = []
        scheduled = nil
        deadline = nil
        closed = nil
        properties = []
    }
}
