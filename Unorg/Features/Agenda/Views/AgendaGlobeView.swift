import SwiftUI

struct AgendaGlobeView: View {
    let viewModel: AgendaScreen.ViewModel
    let onOpen: (NotesIndexService.Section) -> Void

    @State private var anchor: Date
    @State private var focusedIndex: Int
    @State private var request: AgendaGlobeDome.Request?
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    init(viewModel: AgendaScreen.ViewModel, onOpen: @escaping (NotesIndexService.Section) -> Void) {
        self.viewModel = viewModel
        self.onOpen = onOpen
        let anchor = Self.startOfWeek(for: .now)
        _anchor = State(initialValue: anchor)
        _focusedIndex = State(initialValue: Self.index(of: Self.landingDay(in: viewModel.displayedMonth), from: anchor))
    }

    var body: some View {
        let windowWeeks = AgendaConstants.globeWindowWeeks
        let firstIndex = (AgendaGlobeDome.week(of: focusedIndex) - windowWeeks) * 7
        let days = viewModel.days(from: date(at: firstIndex), count: (windowWeeks * 2 + 1) * 7)
        let focusedDay = date(at: focusedIndex)
        let entries = days.first { Calendar.current.isDate($0.date, inSameDayAs: focusedDay) }?.entries ?? []

        let dome = AgendaGlobeDome(
            days: days,
            firstIndex: firstIndex,
            initialIndex: focusedIndex,
            displayedMonth: viewModel.displayedMonth,
            request: request,
            onFocus: { focusedIndex = $0 }
        )

        VStack(spacing: 0) {
            AgendaMonthHeader(
                month: viewModel.displayedMonth,
                onPick: { viewModel.showMonth($0) },
                onMove: { viewModel.moveMonth(by: $0) }
            )

            Divider()

            if horizontalSizeClass == .regular {
                HStack(spacing: 0) {
                    dome
                    Divider()
                    dayList(focusedDay, entries: entries)
                        .frame(width: 380)
                }
            } else {
                dome
                    .containerRelativeFrame(.vertical) { length, _ in length * 0.5 }
                Divider()
                dayList(focusedDay, entries: entries)
            }
        }
        .sensoryFeedback(trigger: focusedIndex) { old, new in
            Calendar.current.isDate(date(at: old), equalTo: date(at: new), toGranularity: .month)
                ? .selection
                : .impact(weight: .medium)
        }
        .onChange(of: focusedIndex) { _, index in
            let day = date(at: index)
            if !Calendar.current.isDate(day, equalTo: viewModel.displayedMonth, toGranularity: .month) {
                viewModel.showMonth(day)
            }
        }
        .onChange(of: viewModel.displayedMonth) { _, month in
            if !Calendar.current.isDate(date(at: focusedIndex), equalTo: month, toGranularity: .month) {
                request = AgendaGlobeDome.Request(index: Self.index(of: Self.landingDay(in: month), from: anchor))
            }
        }
        .onChange(of: viewModel.todayRequest) {
            request = AgendaGlobeDome.Request(index: Self.index(of: .now, from: anchor))
        }
    }

    private func dayList(_ day: Date, entries: [AgendaEntry]) -> some View {
        List {
            if Calendar.current.isDateInToday(day) {
                section("Overdue · Deadlines", entries: entries.filter { $0.isOverdue && $0.kind == .deadline })
                section("Overdue · Scheduled", entries: entries.filter { $0.isOverdue && $0.kind == .scheduled })
                section(
                    "Today · \(day.formatted(.dateTime.weekday(.wide).month(.wide).day()))",
                    entries: entries.filter { !$0.isOverdue && !$0.isUpcoming }
                )
                section("Upcoming Deadlines", entries: entries.filter(\.isUpcoming))
            } else {
                Section {
                    rows(entries)
                } header: {
                    Text(day, format: .dateTime.weekday(.wide).month(.wide).day())
                }
            }
        }
        .overlay {
            if entries.isEmpty {
                ContentUnavailableView(
                    "Nothing Scheduled",
                    systemImage: "calendar",
                    description: Text("Drag the globe or tap a day to see its tasks.")
                )
            }
        }
        .animation(.default, value: entries)
    }

    @ViewBuilder
    private func section(_ title: LocalizedStringKey, entries: [AgendaEntry]) -> some View {
        if !entries.isEmpty {
            Section {
                rows(entries)
            } header: {
                Text(title)
            }
        }
    }

    private func rows(_ entries: [AgendaEntry]) -> some View {
        ForEach(entries) { entry in
            AgendaRow(
                entry: entry,
                noteTitle: viewModel.note(for: entry.task.noteID)?.title,
                onToggle: { viewModel.toggle(entry) },
                onSelect: { viewModel.setTodo($0, for: entry) },
                onOpen: { onOpen(entry.task) },
                onShowDay: entry.isCarriedOver ? { show(entry.date) } : nil
            )
        }
    }

    private func show(_ date: Date) {
        request = AgendaGlobeDome.Request(index: Self.index(of: date, from: anchor))
    }

    private func date(at index: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: index, to: anchor) ?? anchor
    }

    private static func index(of date: Date, from anchor: Date) -> Int {
        Calendar.current.dateComponents([.day], from: anchor, to: Calendar.current.startOfDay(for: date)).day ?? 0
    }

    private static func landingDay(in month: Date) -> Date {
        Calendar.current.isDate(.now, equalTo: month, toGranularity: .month) ? .now : month
    }

    private static func startOfWeek(for date: Date) -> Date {
        Calendar.current.dateInterval(of: .weekOfYear, for: date)?.start ?? Calendar.current.startOfDay(for: date)
    }
}

#Preview {
    NavigationStack {
        AgendaGlobeView(viewModel: AgendaScreen.ViewModel(), onOpen: { _ in })
    }
}
