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
        // Normal fixtures always use five. This deliberately malformed payload confirms that bad server data never reaches the UI.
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

    @Test("Rejects choice questions without options")
    func rejectsMissingQuestionOptions() {
        for type in [QuestionType.singleChoice, .multipleChoice] {
            let response = Fixtures.inProgressResponse(
                question: makeQuestion(type: type, options: [])
            )

            expectValidationError(.missingQuestionOptions) {
                try response.validatedPhase(
                    expectedSessionID: Fixtures.sessionID
                )
            }
        }
    }

    @Test("Rejects duplicate choice option IDs")
    func rejectsDuplicateQuestionOptionIDs() {
        let response = Fixtures.inProgressResponse(
            question: makeQuestion(
                type: .singleChoice,
                options: makeOptions(ids: ["duplicate", "duplicate"])
            )
        )

        expectValidationError(.duplicateQuestionOptionIDs) {
            try response.validatedPhase(
                expectedSessionID: Fixtures.sessionID
            )
        }
    }

    @Test("Rejects invalid multiple-choice selection limits")
    func rejectsInvalidSelectionLimits() {
        let invalidLimits = [
            QuestionValidation(
                required: true,
                min: nil,
                max: nil,
                minSelections: -1,
                maxSelections: 1
            ),
            QuestionValidation(
                required: true,
                min: nil,
                max: nil,
                minSelections: 2,
                maxSelections: 1
            ),
            QuestionValidation(
                required: true,
                min: nil,
                max: nil,
                minSelections: 1,
                maxSelections: 3
            )
        ]

        for validation in invalidLimits {
            let response = Fixtures.inProgressResponse(
                question: makeQuestion(
                    type: .multipleChoice,
                    options: makeOptions(ids: ["one", "two"]),
                    validation: validation
                )
            )

            expectValidationError(.invalidSelectionLimits) {
                try response.validatedPhase(
                    expectedSessionID: Fixtures.sessionID
                )
            }
        }
    }

    @Test("Rejects an invalid number range")
    func rejectsInvalidNumberRange() {
        let response = Fixtures.inProgressResponse(
            question: makeQuestion(
                type: .number,
                validation: QuestionValidation(
                    required: true,
                    min: 10,
                    max: 5,
                    minSelections: nil,
                    maxSelections: nil
                )
            )
        )

        expectValidationError(.invalidNumberRange) {
            try response.validatedPhase(
                expectedSessionID: Fixtures.sessionID
            )
        }
    }

    @Test("Rejects result scores outside zero through one hundred")
    func rejectsInvalidResultScore() {
        for score in [-1, 101] {
            let response = Fixtures.completedResponse(
                result: Result(score: score, category: .good)
            )

            expectValidationError(.invalidResultScore) {
                try response.validatedPhase(
                    expectedSessionID: Fixtures.sessionID
                )
            }
        }
    }

    @Test("Accepts result scores at both documented boundaries")
    func acceptsResultScoreBoundaries() throws {
        for score in [0, 100] {
            let result = Result(score: score, category: .good)
            let response = Fixtures.completedResponse(result: result)

            let phase = try response.validatedPhase(
                expectedSessionID: Fixtures.sessionID
            )

            #expect(
                phase == .completed(
                    result,
                    Progress(current: 5, total: 5)
                )
            )
        }
    }

    @Test("Accepts inclusive question validation boundaries")
    func acceptsQuestionValidationBoundaries() throws {
        let options = makeOptions(ids: ["one", "two"])
        let multipleChoice = makeQuestion(
            type: .multipleChoice,
            options: options,
            validation: QuestionValidation(
                required: false,
                min: nil,
                max: nil,
                minSelections: 0,
                maxSelections: options.count
            )
        )
        let fixedNumber = makeQuestion(
            type: .number,
            validation: QuestionValidation(
                required: true,
                min: 5,
                max: 5,
                minSelections: nil,
                maxSelections: nil
            )
        )

        let multipleChoicePhase = try Fixtures.inProgressResponse(
            question: multipleChoice
        ).validatedPhase(expectedSessionID: Fixtures.sessionID)
        let fixedNumberPhase = try Fixtures.inProgressResponse(
            question: fixedNumber
        ).validatedPhase(expectedSessionID: Fixtures.sessionID)

        #expect(
            multipleChoicePhase == .question(
                multipleChoice,
                Progress(current: 1, total: 5)
            )
        )
        #expect(
            fixedNumberPhase == .question(
                fixedNumber,
                Progress(current: 1, total: 5)
            )
        )
    }

    @Test("Rejects zero total progress")
    func rejectsZeroTotalProgress() {
        // This is the other intentional exception to the five-question fixture: zero is invalid and should be rejected at the boundary.
        let response = Fixtures.inProgressResponse(current: 0, total: 0)

        expectValidationError(.invalidProgress) {
            try response.validatedPhase(
                expectedSessionID: Fixtures.sessionID
            )
        }
    }

    @Test("Rejects zero current progress for a displayed question")
    func rejectsZeroQuestionProgress() {
        let response = Fixtures.inProgressResponse(current: 0, total: 5)

        expectValidationError(.invalidProgress) {
            try response.validatedPhase(
                expectedSessionID: Fixtures.sessionID
            )
        }
    }

    @Test("Rejects incomplete progress for a completed session")
    func rejectsIncompleteCompletedProgress() {
        let response = Fixtures.completedResponse(current: 4, total: 5)

        expectValidationError(.invalidProgress) {
            try response.validatedPhase(
                expectedSessionID: Fixtures.sessionID
            )
        }
    }

    @Test("Accepts valid multiple-choice and number questions")
    func acceptsValidQuestionShapes() throws {
        let options = makeOptions(ids: ["one", "two", "three"])
        let multipleChoice = makeQuestion(
            type: .multipleChoice,
            options: options,
            validation: QuestionValidation(
                required: true,
                min: nil,
                max: nil,
                minSelections: 1,
                maxSelections: 2
            )
        )
        let number = makeQuestion(
            type: .number,
            validation: QuestionValidation(
                required: true,
                min: 0,
                max: 36,
                minSelections: nil,
                maxSelections: nil
            )
        )

        let multipleChoicePhase = try Fixtures.inProgressResponse(
            question: multipleChoice
        ).validatedPhase(expectedSessionID: Fixtures.sessionID)
        let numberPhase = try Fixtures.inProgressResponse(
            question: number
        ).validatedPhase(expectedSessionID: Fixtures.sessionID)

        #expect(
            multipleChoicePhase == .question(
                multipleChoice,
                Progress(current: 1, total: 5)
            )
        )
        #expect(
            numberPhase == .question(
                number,
                Progress(current: 1, total: 5)
            )
        )
    }

    private enum ValidationErrorKind: Equatable {
        case invalidProgress
        case missingQuestion
        case unexpectedResult
        case missingResult
        case unexpectedQuestion
        case missingQuestionOptions
        case duplicateQuestionOptionIDs
        case invalidSelectionLimits
        case invalidNumberRange
        case invalidResultScore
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
            case .missingQuestionOptions:
                actualKind = .missingQuestionOptions
            case .duplicateQuestionOptionIDs:
                actualKind = .duplicateQuestionOptionIDs
            case .invalidSelectionLimits:
                actualKind = .invalidSelectionLimits
            case .invalidNumberRange:
                actualKind = .invalidNumberRange
            case .invalidResultScore:
                actualKind = .invalidResultScore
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

    private func makeQuestion(
        type: QuestionType,
        options: [QuestionOption]? = nil,
        validation: QuestionValidation? = nil
    ) -> Question {
        Question(
            id: "question",
            title: "Question",
            description: nil,
            type: type,
            options: options,
            validation: validation
        )
    }

    private func makeOptions(ids: [String]) -> [QuestionOption] {
        ids.map { id in
            QuestionOption(id: id, title: id)
        }
    }
}
