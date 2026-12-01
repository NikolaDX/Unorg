import SwiftUI

struct AsyncView<Content: View>: View {
    var isLoading: Bool
    @ViewBuilder let content: Content

    var body: some View {
        Group {
            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityLabel("Loading...")
            } else {
                content.transition(.opacity)
            }
        }
        .animation(.default, value: isLoading)
    }
}

#Preview {
    AsyncView(isLoading: true) {
        Text("Loaded")
    }
}
