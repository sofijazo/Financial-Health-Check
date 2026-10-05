//
//  SessionValidationTests.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 5. 10. 2026..
//

import Foundation
import Testing
@testable import Financial_Health_Check

@Suite("Session response validation")
@MainActor
struct SessionValidationTests {
    @Test("Produces question phase from valid response")
    func producesQuestionPhase() throws {
        let response = Fixtures.inProgressResponse()

        let phase = try response.validatedPhase(expectedSessionID: Fixtures.sessionID)

        #expect(
            phase == .question(
                Fixtures.singleChoiceQuestion(),
                Progress(current: 1, total: 5)
            )
        )
    }

    @Test("Produces completed phase from valid response")
    func producesCompletedPhase() throws {
        let response = Fixtures.completedResponse()

        let phase = try response.validatedPhase(expectedSessionID: Fixtures.sessionID)

        #expect(
            phase == .completed(
                Result(score: 78, category: .good),
                Progress(current: 5, total: 5)
            )
        )
    }

    @Test("Rejects a mismatched session ID")
    func rejectsMismatchedSession() {
        let response = Fixtures.inProgressResponse()
        let expectedSessionID = UUID()

        do {
            _ = try response.validatedPhase(
                expectedSessionID: expectedSessionID
            )

            Issue.record("Expected mismatchedSession error.")
        } catch let error as SessionResponseValidationError {
            guard case .mismatchedSession(
                let expected,
                let received
            ) = error else {
                Issue.record(
                    "Expected mismatchedSession, received \(error)."
                )
                return
            }

            #expect(expected == expectedSessionID)
            #expect(received == Fixtures.sessionID)
        } catch {
            Issue.record(
                "Expected SessionResponseValidationError, received \(error)."
            )
        }
    }

    @Test("Rejects invalid progress")
    func rejectsInvalidProgress() {
        let response = Fixtures.inProgressResponse(current: 6, total: 5)

        expectValidationError(.invalidProgress) {
            try response.validatedPhase(
                expectedSessionID: Fixtures.sessionID
            )
        }
    }

    @Test("Rejects negative current progress")
    func rejectsNegativeCurrentProgress() {
        let response = Fixtures.inProgressResponse(
            current: -1,
            total: 5
        )

        expectValidationError(.invalidProgress) {
            try response.validatedPhase(
                expectedSessionID: Fixtures.sessionID
            )
        }
    }

    @Test("Rejects negative total progress")
    func rejectsNegativeTotalProgress() {
        let response = Fixtures.inProgressResponse(
            current: 0,
            total: -1
        )

        expectValidationError(.invalidProgress) {
            try response.validatedPhase(
                expectedSessionID: Fixtures.sessionID
            )
        }
    }

    @Test("Rejects in-progress response without question")
    func rejectsMissingQuestion() {
        let response = Fixtures.inProgressResponse(question: nil)

        expectValidationError(.missingQuestion) {
            try response.validatedPhase(
                expectedSessionID: Fixtures.sessionID
            )
        }
    }

    @Test("Rejects completed response without result")
    func rejectsMissingResult() {
        let response = Fixtures.completedResponse(result: nil)

        expectValidationError(.missingResult) {
            try response.validatedPhase(
                expectedSessionID: Fixtures.sessionID
            )
        }
    }

    @Test("Rejects result in an in-progress response")
    func rejectsUnexpectedResult() {
        let response = Fixtures.inProgressResponse(
            result: Result(
                score: 50,
                category: .fair
            )
        )

        expectValidationError(.unexpectedResult) {
            try response.validatedPhase(
                expectedSessionID: Fixtures.sessionID
            )
        }
    }

    @Test("Rejects question in a completed response")
    func rejectsUnexpectedQuestion() {
        let response = Fixtures.completedResponse(question: Fixtures.singleChoiceQuestion())

        expectValidationError(.unexpectedQuestion) {
            try response.validatedPhase(
                expectedSessionID: Fixtures.sessionID
            )
        }
    }

    private enum ValidationErrorKind: Equatable {
        case invalidProgress
        case missingQuestion
        case unexpectedResult
        case missingResult
        case unexpectedQuestion
    }

    private func expectValidationError(
        _ expectedKind: ValidationErrorKind,
        performing operation: () throws -> HealthCheckPhase
    ) {
        do {
            _ = try operation()
            Issue.record(
                "Expected \(expectedKind) validation error."
            )
        } catch let error as SessionResponseValidationError {
            let actualKind: ValidationErrorKind?

            switch error {
            case .invalidProgress:
                actualKind = .invalidProgress
            case .missingQuestion:
                actualKind = .missingQuestion
            case .unexpectedResult:
                actualKind = .unexpectedResult
            case .missingResult:
                actualKind = .missingResult
            case .unexpectedQuestion:
                actualKind = .unexpectedQuestion
            case .mismatchedSession:
                actualKind = nil
            }

            #expect(actualKind == expectedKind)
        } catch {
            Issue.record(
                "Expected SessionResponseValidationError, received \(error)."
            )
        }
    }
}
