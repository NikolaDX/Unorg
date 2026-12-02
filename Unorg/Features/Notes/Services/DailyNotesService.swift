import Foundation
import os

@Observable
final class DailyNotesService {
    static let shared = DailyNotesService()

    private(set) var notes: [DailyNote] = []

    let directory: URL
    private let documentService: OrgDocumentService
    private let index: NotesIndexService
    private let logger = Logger(subsystem: "Unorg", category: "DailyNotes")

    init(
        directory: URL = URL.documentsDirectory.appending(path: DocumentConstants.notesFolderName),
        documentService: OrgDocumentService = .shared,
        index: NotesIndexService = .shared
    ) {
        self.directory = directory
        self.documentService = documentService
        self.index = index
    }

    func loadAll() async throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let urls = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)

        index.reset()
        var loaded: [DailyNote] = []
        for url in urls {
            guard var note = DailyNote(fileURL: url) else { continue }
            do {
                let document = try await documentService.load(from: url)
                note.preview = document.plainTextPreview(maxLength: DocumentConstants.previewLength)
                index.update(noteID: note.id, date: note.date, document: document)
            } catch {
                logger.error("Couldn't read \(url.lastPathComponent): \(error.localizedDescription)")
            }
            loaded.append(note)
        }
        notes = loaded.sorted { $0.date > $1.date }
    }

    @discardableResult
    func ensureNote(for date: Date = .now) async throws -> DailyNote {
        let note = DailyNote(date: date, directory: directory)
        if let existing = notes.first(where: { $0.id == note.id }) {
            return existing
        }
        if !FileManager.default.fileExists(atPath: note.fileURL.path()) {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try Data().write(to: note.fileURL)
        }
        notes.append(note)
        notes.sort { $0.date > $1.date }
        return note
    }

    func setTodo(_ keyword: OrgTodoKeyword, noteID: DailyNote.ID, headingIndex: Int) async throws {
        guard let note = notes.first(where: { $0.id == noteID }) else { return }
        var document = try await documentService.load(from: note.fileURL)
        let headings = document.blocks.indices.filter { document.blocks[$0].kind == .heading }
        guard headings.indices.contains(headingIndex) else { return }
        document.blocks[headings[headingIndex]].setTodo(keyword)
        try await documentService.save(document, to: note.fileURL)
        noteDidSave(noteID, document: document)
    }

    func noteDidSave(_ noteID: DailyNote.ID, document: OrgDocument) {
        guard let position = notes.firstIndex(where: { $0.id == noteID }) else { return }
        notes[position].preview = document.plainTextPreview(maxLength: DocumentConstants.previewLength)
        index.update(noteID: noteID, date: notes[position].date, document: document)
    }
}
