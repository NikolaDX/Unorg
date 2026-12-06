import SwiftUI

struct AgendaScreen: View {
    let onOpen: (NotesIndexService.Section) -> Void

    @State private var viewModel = ViewModel()
    //@AppStorage("agendaMode") private var mode = AgendaMode.list

    init(onOpen: @escaping (NotesIndexService.Section) -> Void = { _ in }) {
        self.onOpen = onOpen
    }

    var body: some View {
        Group {
//            switch mode {
//            case .list:
//                AgendaListView(viewModel: viewModel, onOpen: onOpen)
//            case .calendar:
//                AgendaCalendarView(viewModel: viewModel, onOpen: onOpen)
//            case .globe:
//                AgendaGlobeView(viewModel: viewModel, onOpen: onOpen)
//            }
            AgendaGlobeView(viewModel: viewModel, onOpen: onOpen)
        }
        .navigationTitle("Agenda")
        .toolbarTitleDisplayMode(.inline)
//        .toolbar {
//            ToolbarItem(placement: .principal) {
//                Picker("View", selection: $mode) {
//                    ForEach(AgendaMode.allCases) { mode in
//                        Text(mode.title).tag(mode)
//                    }
//                }
//                .pickerStyle(.segmented)
//                .fixedSize()
//            }
//            if mode != .list {
//                ToolbarItem(placement: .primaryAction) {
//                    Button("Today") {
//                        viewModel.goToToday()
//                    }
//                }
//            }
//        }
    }
}

#Preview {
    NavigationStack {
        AgendaScreen()
    }
}
