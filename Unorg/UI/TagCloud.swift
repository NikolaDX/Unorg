import SwiftUI

struct TagCloud: View {
    let tags: [NotesIndexService.TagSummary]
    let action: (String) -> Void

    var body: some View {
        FlowLayout() {
            ForEach(tags) { tag in
                Button {
                    action(tag.name)
                } label: {
                    TagChip(name: tag.name)
                }
                .accessibilityLabel("#\(tag.name), \(tag.count) headings")
            }
        }
        .buttonStyle(.borderless)
        .padding(.vertical, 4)
    }
}

#Preview {
    List {
        TagCloud(
            tags: [
                NotesIndexService.TagSummary(name: "work", count: 3, lastUsed: .now),
                NotesIndexService.TagSummary(name: "home", count: 1, lastUsed: .now)
            ],
            action: { _ in }
        )
    }
}
