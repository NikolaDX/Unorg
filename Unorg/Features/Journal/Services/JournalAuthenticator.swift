import Foundation
import LocalAuthentication
import os

final class JournalAuthenticator {
    static let shared = JournalAuthenticator()

    private let logger = Logger(subsystem: "Unorg", category: "JournalAuth")

    func authenticate() async -> Bool {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            if let error, LAError.Code(rawValue: error.code) == .passcodeNotSet {
                return true
            }
            logger.error("Journal authentication unavailable: \(error?.localizedDescription ?? "unknown")")
            return false
        }
        do {
            return try await context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: String(localized: "Unlock your journal")
            )
        } catch {
            logger.info("Journal authentication failed: \(error.localizedDescription)")
            return false
        }
    }
}
