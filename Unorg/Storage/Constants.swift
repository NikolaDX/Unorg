import CoreGraphics

enum Layout {
    static let editorHorizontalPadding: CGFloat = 20
    static let blockSpacing: CGFloat = 6
    static let headingTopSpacing: CGFloat = 10
    static let indentPerLevel: CGFloat = 22
    static let todoCheckboxWidth: CGFloat = 24
    static let todoCheckboxSpacing: CGFloat = 10
    static let toolbarButtonSize: CGFloat = 44
    static let tableCellMinWidth: CGFloat = 96
}

enum DocumentConstants {
    static let notesFolderName = "Notes"
    static let journalFolderName = "Journal"
    static let journalSuffix = "journal"
    static let fileExtension = "org"
    static let previewLength = 160
}
