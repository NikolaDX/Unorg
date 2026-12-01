import SwiftUI

struct NoteRow: View {
    let note: DailyNote

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline) {
                Text(note.title)
                    .font(.headline)
                if note.isToday {
                    Text("Today")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tint)
                }
            }

            Text("\(Text(note.weekday).foregroundStyle(.primary))  \(previewText)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private var previewText: Text {
        note.preview.isEmpty ? Text("No additional text") : Text(note.preview)
    }
}

#Preview {
    List {
        NoteRow(note: DailyNote(date: .now, directory: .temporaryDirectory, preview: "Buy milk, call the bank and plan the week."))
        NoteRow(note: DailyNote(date: .now.addingTimeInterval(-86_400), directory: .temporaryDirectory))
    }
}
