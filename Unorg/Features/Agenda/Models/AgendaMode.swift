import Foundation

enum AgendaMode: String, CaseIterable, Identifiable {
    case list
    case calendar
    case globe

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .list: "List"
        case .calendar: "Calendar"
        case .globe: "Globe"
        }
    }
}
