import Foundation

final class OrgDocumentService {
    static let shared = OrgDocumentService()

    private let parser = OrgParser()
    private let serializer = OrgSerializer()

    func load(from url: URL) async throws -> OrgDocument {
        guard FileManager.default.fileExists(atPath: url.path()) else {
            return parser.parse("")
        }
        let source = try String(contentsOf: url, encoding: .utf8)
        return parser.parse(source)
    }

    func save(_ document: OrgDocument, to url: URL) async throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try serializer.serialize(document).write(to: url, atomically: true, encoding: .utf8)
    }

    func source(of document: OrgDocument) -> String {
        serializer.serialize(document)
    }
}
