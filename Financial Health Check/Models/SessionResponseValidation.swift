//
//  SessionResponseValidation.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 8. 10. 2026..
//

import Foundation

enum SessionResponseValidationError: LocalizedError {
    case mismatchedSession(expected: UUID, received: UUID)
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
    
    var errorDescription: String? { // computed property for the descrpition of each error option
        switch self {
        case .mismatchedSession:
            return "The server returned a different session than the one we have saved locally."

        case .invalidProgress:
            return "The server returned invalid number of questions (e.g. negative) or progress within the questionnaire (e.g. progress higher than the total number of questions)."

        case .missingQuestion:
            return "The server did not include the current question in its response."

        case .unexpectedResult:
            return "The server returned a result before the session was completed."

        case .missingResult:
            return "The completed session did not include a result."

        case .unexpectedQuestion:
            return "The completed session unexpectedly included another question."

        case .missingQuestionOptions:
            return "The server returned a choice question without any response options."

        case .duplicateQuestionOptionIDs:
            return "The server returned a choice question with duplicate response option IDs."

        case .invalidSelectionLimits:
            return "The server returned invalid selection limits for this question (e.g. minimum > maximum)."

        case .invalidNumberRange:
            return "The server returned an invalid number range for this question (e.g. minimum > maximum)."

        case .invalidResultScore:
            return "The server returned a result outside the expected score range (0-100)."
        }
    }
}

extension SessionResponse {
    // treat the server response as untrusted until its fields form one coherent phase that the UI can safely render
    func validatedPhase(expectedSessionID: UUID) throws -> HealthCheckPhase {
        // check if the id we have is the one that is stored
        guard sessionID == expectedSessionID else {
            throw SessionResponseValidationError.mismatchedSession(expected: expectedSessionID, received: sessionID)
        }

        // check that the progress is valid
        guard progress.current >= 0, progress.total > 0, progress.current <= progress.total else {
            throw SessionResponseValidationError.invalidProgress
        }

        // makes sure that the phase correspons correctly to weather or not the question and result fileds are nil
        switch status {
        case .inProgress:
            guard let question else {
                throw SessionResponseValidationError.missingQuestion
            }

            guard result == nil else {
                throw SessionResponseValidationError.unexpectedResult
            }

            guard progress.current > 0 else {
                throw SessionResponseValidationError.invalidProgress
            }

            try question.validateForDisplay()

            return .question(question, progress)

        case .completed:
            guard let result else {
                throw SessionResponseValidationError.missingResult
            }

            guard question == nil else {
                throw SessionResponseValidationError.unexpectedQuestion
            }

            guard progress.current == progress.total else {
                throw SessionResponseValidationError.invalidProgress
            }

            guard (0...100).contains(result.score) else {
                throw SessionResponseValidationError.invalidResultScore
            }

            return .completed(result, progress)
        }
    }
}

private extension Question {
    func validateForDisplay() throws {
        switch type {
        case .singleChoice:
            try validatedOptions()

        case .multipleChoice:
            let options = try validatedOptions()

            // checks that the max and min for the selected options are valid
            guard minimumSelectionCount >= 0, maximumSelectionCount >= 0, minimumSelectionCount <= maximumSelectionCount, maximumSelectionCount <= options.count else {
                throw SessionResponseValidationError.invalidSelectionLimits
            }

        case .number:
            // checks that the min is not hogher then the max
            if let minimum = validation?.min, let maximum = validation?.max, minimum > maximum {
                throw SessionResponseValidationError.invalidNumberRange
            }
        }
    }

    @discardableResult // we use this because sometimes we just want to see if this function throws and we do not need teh actual options
    func validatedOptions() throws -> [QuestionOption] {
        // checks if the options even exist
        guard let options, !options.isEmpty else {
            throw SessionResponseValidationError.missingQuestionOptions
        }

        // checks that there are no duplicate options by mapping their ids
        guard Set(options.map(\.id)).count == options.count else {
            throw SessionResponseValidationError.duplicateQuestionOptionIDs
        }

        return options
    }
}

extension Question {
    var isRequired: Bool {
        validation?.required == true
    }

    var minimumSelectionCount: Int {
        validation?.minSelections ?? (isRequired ? 1 : 0)
    }

    var maximumSelectionCount: Int {
        validation?.maxSelections
            ?? options?.count
            ?? 1
    }
}
