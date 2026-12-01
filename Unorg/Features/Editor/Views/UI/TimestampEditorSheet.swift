import SwiftUI

struct TimestampEditorSheet: View {
    let title: LocalizedStringKey
    let original: OrgTimestamp?
    let onSave: (OrgTimestamp) -> Void
    let onRemove: () -> Void

    @State private var date: Date
    @State private var includesTime: Bool
    @Environment(\.dismiss) private var dismiss

    init(
        title: LocalizedStringKey,
        timestamp: OrgTimestamp?,
        onSave: @escaping (OrgTimestamp) -> Void,
        onRemove: @escaping () -> Void
    ) {
        self.title = title
        self.original = timestamp
        self.onSave = onSave
        self.onRemove = onRemove
        _date = State(initialValue: timestamp?.date ?? .now)
        _includesTime = State(initialValue: timestamp?.includesTime ?? false)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        quickDateButton("Today", daysFromNow: 0)
                        quickDateButton("Tomorrow", daysFromNow: 1)
                        quickDateButton("Next Week", daysFromNow: 7)
                    }
                    .buttonStyle(.bordered)
                    .frame(maxWidth: .infinity)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())

                Section {
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                    Toggle("Time", isOn: $includesTime.animation())
                    if includesTime {
                        DatePicker("Time", selection: $date, displayedComponents: .hourAndMinute)
                    }
                }

                if original != nil {
                    Section {
                        Button("Remove Date", role: .destructive) {
                            onRemove()
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        onSave(OrgTimestamp(
                            date: date,
                            includesTime: includesTime,
                            isActive: original?.isActive ?? true,
                            suffix: original?.suffix
                        ))
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func quickDateButton(_ title: LocalizedStringKey, daysFromNow: Int) -> some View {
        Button(title) {
            let calendar = Calendar.current
            let day = calendar.date(byAdding: .day, value: daysFromNow, to: .now) ?? .now
            let time = calendar.dateComponents([.hour, .minute], from: date)
            date = calendar.date(bySettingHour: time.hour ?? 9, minute: time.minute ?? 0, second: 0, of: day) ?? day
        }
    }
}

#Preview {
    TimestampEditorSheet(title: "Schedule", timestamp: OrgTimestamp(date: .now), onSave: { _ in }, onRemove: {})
}
