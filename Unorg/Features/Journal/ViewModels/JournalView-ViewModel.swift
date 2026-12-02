import SwiftUI
import os

extension JournalView {
    @Observable
    final class ViewModel {
        enum State: Equatable {
            case loading
            case failed(String)
            case loaded
        }

        var text = "" {
            didSet {
                if state == .loaded, text != oldValue {
                    scheduleSave()
                }
            }
        }
        private(set) var state: State = .loading

        let note: DailyNote
        private let service: JournalService
        private var saveTask: Task<Void, Never>?
        private let logger = Logger(subsystem: "Unorg", category: "Journal")

        init(note: DailyNote, service: JournalService = .shared) {
            self.note = note
            self.service = service
        }

        func load() async {
            state = .loading
            do {
                text = try await service.load(for: note)
                state = .loaded
            } catch {
                logger.error("Loading journal failed: \(error.localizedDescription)")
                state = .failed(error.localizedDescription)
            }
        }

        func saveNow() async {
            guard state == .loaded else { return }
            saveTask?.cancel()
            saveTask = nil
            await save()
        }

        private func scheduleSave() {
            saveTask?.cancel()
            saveTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                await self?.save()
            }
        }

        private func save() async {
            do {
                try await service.save(text, for: note)
            } catch {
                logger.error("Saving journal failed: \(error.localizedDescription)")
            }
        }
    }
}
