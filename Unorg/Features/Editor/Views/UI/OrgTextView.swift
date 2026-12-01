import SwiftUI

enum OrgTextEvent {
    case changed(String)
    case returned(NSRange)
    case deletedAtStart
    case began
    case ended
    case selectionChanged(NSRange)
}

enum OrgTextStyle: Equatable {
    case body
    case heading(level: Int)
    case todo(isDone: Bool)
}

#if canImport(UIKit)
import UIKit

struct OrgTextView: UIViewRepresentable {
    let text: String
    let style: OrgTextStyle
    let focusRequest: EditorFocusRequest?
    let resignsFocus: Bool
    let onEvent: (OrgTextEvent) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> BlockTextView {
        let view = BlockTextView()
        view.delegate = context.coordinator
        view.backgroundColor = .clear
        view.isScrollEnabled = false
        view.textContainerInset = .zero
        view.textContainer.lineFragmentPadding = 0
        view.adjustsFontForContentSizeCategory = true
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.onDeleteAtStart = { [weak coordinator = context.coordinator] in
            coordinator?.parent.onEvent(.deletedAtStart)
        }
        context.coordinator.apply(text: text, style: style, to: view)
        return view
    }

    func updateUIView(_ view: BlockTextView, context: Context) {
        let coordinator = context.coordinator
        coordinator.parent = self

        if view.text != text || coordinator.style != style {
            coordinator.apply(text: text, style: style, to: view)
        }

        if let request = focusRequest, request.token != coordinator.appliedFocusToken {
            coordinator.appliedFocusToken = request.token
            Task { @MainActor in
                if !view.isFirstResponder {
                    view.becomeFirstResponder()
                }
                let length = (view.text as NSString).length
                view.selectedRange = NSRange(location: min(request.offset, length), length: 0)
            }
        } else if resignsFocus, view.isFirstResponder {
            Task { @MainActor in
                view.resignFirstResponder()
            }
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: BlockTextView, context: Context) -> CGSize? {
        guard let width = proposal.width, width.isFinite, width > 0 else { return nil }
        let fitting = uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        return CGSize(width: width, height: ceil(fitting.height))
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: OrgTextView
        var style: OrgTextStyle?
        var appliedFocusToken: UUID?

        init(parent: OrgTextView) {
            self.parent = parent
        }

        func apply(text: String, style: OrgTextStyle, to view: UITextView) {
            self.style = style
            let selection = view.selectedRange
            if view.text != text {
                view.text = text
            }
            restyle(view)
            view.typingAttributes = OrgTextAttributes.base(for: style)
            if view.isFirstResponder {
                let length = (view.text as NSString).length
                view.selectedRange = NSRange(location: min(selection.location, length), length: 0)
            }
        }

        func restyle(_ view: UITextView) {
            guard let style, view.markedTextRange == nil else { return }
            let storage = view.textStorage
            storage.beginEditing()
            storage.setAttributes(OrgTextAttributes.base(for: style), range: NSRange(location: 0, length: storage.length))
            for range in OrgTimestamp.ranges(in: view.text) {
                storage.addAttributes(OrgTextAttributes.timestamp(tint: view.tintColor), range: range)
            }
            storage.endEditing()
        }

        func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
            if text == "\n" {
                parent.onEvent(.returned(range))
                return false
            }
            if text.contains(where: \.isNewline) {
                let flattened = text.split(whereSeparator: \.isNewline).joined(separator: " ")
                let updated = (textView.text as NSString).replacingCharacters(in: range, with: flattened)
                textView.text = updated
                textView.selectedRange = NSRange(location: range.location + (flattened as NSString).length, length: 0)
                textViewDidChange(textView)
                return false
            }
            return true
        }

        func textViewDidChange(_ textView: UITextView) {
            restyle(textView)
            parent.onEvent(.changed(textView.text))
        }

        func textViewDidBeginEditing(_ textView: UITextView) {
            parent.onEvent(.began)
        }

        func textViewDidEndEditing(_ textView: UITextView) {
            parent.onEvent(.ended)
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            parent.onEvent(.selectionChanged(textView.selectedRange))
        }
    }
}

final class BlockTextView: UITextView {
    var onDeleteAtStart: (() -> Void)?

    override func deleteBackward() {
        if selectedRange.location == 0, selectedRange.length == 0 {
            onDeleteAtStart?()
            return
        }
        super.deleteBackward()
    }
}

private enum OrgTextAttributes {
    static func base(for style: OrgTextStyle) -> [NSAttributedString.Key: Any] {
        var attributes: [NSAttributedString.Key: Any] = [
            .font: font(for: style),
            .foregroundColor: UIColor.label,
        ]
        if case .todo(isDone: true) = style {
            attributes[.foregroundColor] = UIColor.secondaryLabel
            attributes[.strikethroughStyle] = NSUnderlineStyle.single.rawValue
        }
        return attributes
    }

    static func timestamp(tint: UIColor) -> [NSAttributedString.Key: Any] {
        [
            .foregroundColor: tint,
            .backgroundColor: tint.withAlphaComponent(0.12),
        ]
    }

    private static func font(for style: OrgTextStyle) -> UIFont {
        let (textStyle, size, weight): (UIFont.TextStyle, CGFloat, UIFont.Weight) = switch style {
        case .body, .todo: (.body, 17, .regular)
        case .heading(level: 1): (.title2, 22, .bold)
        case .heading(level: 2): (.title3, 20, .semibold)
        case .heading: (.headline, 17, .semibold)
        }
        return UIFontMetrics(forTextStyle: textStyle).scaledFont(for: .systemFont(ofSize: size, weight: weight))
    }
}

#else

struct OrgTextView: View {
    let text: String
    let style: OrgTextStyle
    let focusRequest: EditorFocusRequest?
    let resignsFocus: Bool
    let onEvent: (OrgTextEvent) -> Void

    var body: some View {
        TextField("", text: Binding(get: { text }, set: { onEvent(.changed($0)) }), axis: .vertical)
            .textFieldStyle(.plain)
            .font(font)
            .strikethrough(style == .todo(isDone: true))
            .onSubmit {
                onEvent(.returned(NSRange(location: (text as NSString).length, length: 0)))
            }
    }

    private var font: Font {
        switch style {
        case .body, .todo: .body
        case .heading(level: 1): .title2.bold()
        case .heading(level: 2): .title3.weight(.semibold)
        case .heading: .headline
        }
    }
}

#endif

#Preview {
    VStack(alignment: .leading, spacing: 12) {
        OrgTextView(text: "Heading", style: .heading(level: 1), focusRequest: nil, resignsFocus: false) { _ in }
        OrgTextView(text: "Meet on <2026-12-01 Tue>", style: .body, focusRequest: nil, resignsFocus: false) { _ in }
        OrgTextView(text: "Done task", style: .todo(isDone: true), focusRequest: nil, resignsFocus: false) { _ in }
    }
    .padding()
}
