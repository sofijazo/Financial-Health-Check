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

        // were expecting that the func throws an error thats why we have this stuff in the brackets
        #expect(throws: SessionResponseValidationError.self) {
            try response.validatedPhase(
                expectedSessionID: UUID() //give a different id here
            )
        }
    }

    @Test("Rejects invalid progress")
    func rejectsInvalidProgress() {
        let response = Fixtures.inProgressResponse(current: 6, total: 5)

        #expect(throws: SessionResponseValidationError.self) {
            try response.validatedPhase(
                expectedSessionID: Fixtures.sessionID
            )
        }
    }

    @Test("Rejects in-progress response without question")
    func rejectsMissingQuestion() {
        let response = Fixtures.inProgressResponse(question: nil)

        #expect(throws: SessionResponseValidationError.self) {
            try response.validatedPhase(
                expectedSessionID: Fixtures.sessionID
            )
        }
    }

    @Test("Rejects completed response without result")
    func rejectsMissingResult() {
        let response = Fixtures.completedResponse(result: nil)

        #expect(throws: SessionResponseValidationError.self) {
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

        #expect(throws: SessionResponseValidationError.self) {
            try response.validatedPhase(
                expectedSessionID: Fixtures.sessionID
            )
        }
    }

    @Test("Rejects question in a completed response")
    func rejectsUnexpectedQuestion() {
        let response = Fixtures.completedResponse(question: Fixtures.singleChoiceQuestion())

        #expect(throws: SessionResponseValidationError.self) {
            try response.validatedPhase(
                expectedSessionID: Fixtures.sessionID
            )
        }
    }
}
