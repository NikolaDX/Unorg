import SwiftUI

struct TagEditorSheet: View {
    let tags: [String]
    let suggestions: [String]
    let onAdd: (String) -> Void
    let onRemove: (String) -> Void

    @State private var text = ""
    @FocusState private var isFieldFocused: Bool
    @Environment(\.dismiss) private var dismiss

    private var filteredSuggestions: [String] {
        let query = text.trimmingCharacters(in: .whitespaces).trimmingPrefix("#")
        return suggestions.filter { suggestion in
            !tags.contains { $0.caseInsensitiveCompare(suggestion) == .orderedSame }
                && (query.isEmpty || suggestion.localizedStandardContains(query))
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Image(systemName: "number")
                            .foregroundStyle(.secondary)
                        TextField("Add a tag", text: $text)
                            .focused($isFieldFocused)
                            .submitLabel(.done)
                            .autocorrectionDisabled()
                            #if os(iOS)
                            .textInputAutocapitalization(.never)
                            #endif
                            .onSubmit(addTypedTag)
                    }
                } footer: {
                    if let normalized = OrgTag.normalize(text), normalized != text.trimmingCharacters(in: .whitespaces) {
                        Text("Will be saved as #\(normalized)")
                    }
                }

                if !tags.isEmpty {
                    Section("On This Heading") {
                        chips(tags, systemImage: "xmark", label: "Remove", action: onRemove)
                    }
                }

                if !filteredSuggestions.isEmpty {
                    Section(text.isEmpty ? "All Tags" : "Suggestions") {
                        chips(filteredSuggestions, systemImage: nil, label: "Add") { tag in
                            onAdd(tag)
                            text = ""
                        }
                    }
                }
            }
            .navigationTitle("Tags")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        addTypedTag()
                        dismiss()
                    }
                }
            }
            .onAppear { isFieldFocused = true }
        }
        .presentationDetents([.medium, .large])
    }

    private func chips(
        _ names: [String],
        systemImage: String?,
        label: LocalizedStringKey,
        action: @escaping (String) -> Void
    ) -> some View {
        FlowLayout() {
            ForEach(names, id: \.self) { name in
                Button {
                    action(name)
                } label: {
                    TagChip(name: name, trailingSystemImage: systemImage)
                }
                .accessibilityLabel(Text("\(Text(label)) #\(name)"))
            }
        }
        .buttonStyle(.plain)
        .padding(.vertical, 4)
    }

    private func addTypedTag() {
        guard OrgTag.normalize(text) != nil else { return }
        onAdd(text)
        text = ""
    }
}

#Preview {
    TagEditorSheet(tags: ["shopping"], suggestions: ["work", "ideas", "shopping"], onAdd: { _ in }, onRemove: { _ in })
}
