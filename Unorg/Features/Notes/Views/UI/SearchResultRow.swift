import SwiftUI

struct SearchResultRow: View {
    let section: NotesIndexService.Section
    let query: String
    var dateTitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if let todo = section.todo {
                    Image(systemName: todo.systemImage)
                        .foregroundStyle(todo.tint)
                        .imageScale(.small)
                }
                Text(highlighted(title))
                    .font(.headline)
                    .strikethrough(section.isCompleted)
                    .lineLimit(1)
            }

            if let snippet {
                Text(highlighted(snippet))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            if dateTitle != nil || !section.effectiveTags.isEmpty {
                FlowLayout(spacing: 4, lineSpacing: 4) {
                    if let dateTitle {
                        Text(dateTitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    ForEach(section.effectiveTags, id: \.self) { tag in
                        TagChip(name: tag)
                    }
                }
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private var title: String {
        section.title.isEmpty ? (section.body.first ?? "") : section.title
    }

    private var snippet: String? {
        let lines = section.title.isEmpty ? Array(section.body.dropFirst()) : section.body
        if !query.isEmpty, let match = lines.first(where: { $0.localizedStandardContains(query) }) {
            return match
        }
        return lines.first
    }

    private func highlighted(_ text: String) -> AttributedString {
        var attributed = AttributedString(text)
        guard !query.isEmpty,
              let range = text.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]),
              let attributedRange = Range(range, in: attributed) else {
            return attributed
        }
        attributed[attributedRange].inlinePresentationIntent = .stronglyEmphasized
        attributed[attributedRange].foregroundColor = .primary
        return attributed
    }
}

#Preview {
    List {
        SearchResultRow(
            section: NotesIndexService.Section(
                id: "1",
                noteID: "2026-12-01",
                noteDate: .now,
                headingIndex: 0,
                title: "Groceries",
                level: 1,
                todo: nil,
                tags: ["shopping"],
                effectiveTags: ["shopping"],
                body: ["Apples · 6", "Milk · 1"]
            ),
            query: "milk"
        )
    }
}
