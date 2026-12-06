import Foundation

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

enum AgendaConstants {
    static let deadlineWarningDays = 7
    static let listPageDays = 14
    static let maxCalendarZoom: CGFloat = 4
    static let monthPickerYearRange = 50
    static let globeColumnAngle: CGFloat = 0.36
    static let globeRowAngle: CGFloat = 0.36
    static let globeWindowWeeks = 6
    static let globeAnimatedJumpWeeks = 8
}

enum DocumentConstants {
    static let notesFolderName = "Notes"
    static let journalFolderName = "Journal"
    static let journalSuffix = "journal"
    static let fileExtension = "org"
    static let previewLength = 160
}
