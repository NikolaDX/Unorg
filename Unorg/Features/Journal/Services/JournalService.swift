import Foundation

final class JournalService {
    static let shared = JournalService()

    let directory: URL

    init(directory: URL = URL.documentsDirectory.appending(path: DocumentConstants.journalFolderName)) {
        self.directory = directory
    }

    func fileURL(for note: DailyNote) -> URL {
        directory.appending(path: "\(note.id)-\(DocumentConstants.journalSuffix).\(DocumentConstants.fileExtension)")
    }

    func load(for note: DailyNote) async throws -> String {
        let url = fileURL(for: note)
        guard FileManager.default.fileExists(atPath: url.path()) else { return "" }
        return try String(contentsOf: url, encoding: .utf8)
    }

    func save(_ text: String, for note: DailyNote) async throws {
        let url = fileURL(for: note)
        if text.isEmpty, !FileManager.default.fileExists(atPath: url.path()) {
            return
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try text.write(to: url, atomically: true, encoding: .utf8)
    }
}
