import SwiftUI

struct TagChip: View {
    let name: String
    var trailingSystemImage: String?

    var body: some View {
        let color = TagColor.color(for: name)
        HStack(spacing: 3) {
            Text(verbatim: "#\(name)")
                .lineLimit(1)
            if let trailingSystemImage {
                Image(systemName: trailingSystemImage)
                    .imageScale(.small)
            }
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.15), in: .capsule)
    }
}

enum TagColor {
    private static let palette: [Color] = [.red, .orange, .green, .teal, .blue, .indigo, .purple, .pink, .brown]

    static func color(for tag: String) -> Color {
        palette[Int(stableHash(tag.lowercased()) % UInt64(palette.count))]
    }

    private static func stableHash(_ string: String) -> UInt64 {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in string.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x0000_0100_0000_01b3
        }
        return hash
    }
}

#Preview {
    HStack {
        TagChip(name: "shopping")
        TagChip(name: "work")
        TagChip(name: "ideas", trailingSystemImage: "xmark")
    }
}
