import SwiftUI

struct MonthPicker: View {
    let onSelect: (Date) -> Void

    @State private var month: Int
    @State private var year: Int

    private let calendar = Calendar.current

    init(month date: Date, onSelect: @escaping (Date) -> Void) {
        self.onSelect = onSelect
        let components = Calendar.current.dateComponents([.month, .year], from: date)
        _month = State(initialValue: components.month ?? 1)
        _year = State(initialValue: components.year ?? 2000)
    }

    var body: some View {
        HStack(spacing: 0) {
            Picker("Month", selection: $month) {
                ForEach(Array(calendar.standaloneMonthSymbols.enumerated()), id: \.offset) { index, name in
                    Text(name).tag(index + 1)
                }
            }
            Picker("Year", selection: $year) {
                ForEach(years, id: \.self) { year in
                    Text(year, format: .number.grouping(.never)).tag(year)
                }
            }
        }
        .pickerStyle(.wheel)
        .frame(width: 300)
        .padding(.horizontal)
        .onChange(of: month) { select() }
        .onChange(of: year) { select() }
    }

    private var years: ClosedRange<Int> {
        let current = calendar.component(.year, from: .now)
        let range = AgendaConstants.monthPickerYearRange
        return min(year, current - range)...max(year, current + range)
    }

    private func select() {
        if let date = calendar.date(from: DateComponents(year: year, month: month)) {
            onSelect(date)
        }
    }
}

#Preview {
    MonthPicker(month: .now, onSelect: { _ in })
}
