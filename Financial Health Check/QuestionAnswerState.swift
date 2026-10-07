//
//  QuestionAnswerState.swift
//  Financial Health Check
//

import Foundation

enum QuestionNumberParser {
    static func parse(
        _ text: String,
        decimalSeparator: String = Locale.current.decimalSeparator ?? "."
    ) -> Double? {
        let trimmedText = text.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmedText.isEmpty else {
            return nil
        }

        let allowedCharacters = CharacterSet.decimalDigits.union(
            CharacterSet(charactersIn: decimalSeparator + "+-")
        )

        guard trimmedText.unicodeScalars.allSatisfy(
            allowedCharacters.contains
        ) else {
            return nil
        }

        let normalizedText = decimalSeparator == "."
            ? trimmedText
            : trimmedText.replacingOccurrences(
                of: decimalSeparator,
                with: "."
            )

        guard let value = Double(normalizedText), value.isFinite else {
            return nil
        }

        return value
    }
}

struct QuestionAnswerDraft {
    var singleChoiceID: String?
    var multipleChoiceIDs: Set<String> = []
    var numberText = ""

    mutating func toggleMultipleChoice(
        _ optionID: String,
        maximum: Int
    ) -> Bool {
        if multipleChoiceIDs.remove(optionID) != nil {
            return true
        }

        guard multipleChoiceIDs.count < maximum else {
            return false
        }

        multipleChoiceIDs.insert(optionID)
        return true
    }
}

struct QuestionAnswerEvaluation {
    enum Status {
        case empty
        case valid(Answer)
        case invalid(String)
    }

    let hasInput: Bool
    let status: Status

    var invalidMessage: String? {
        guard case .invalid(let message) = status else {
            return nil
        }

        return message
    }
}

enum QuestionAnswerEvaluator {
    static func evaluate(
        _ draft: QuestionAnswerDraft,
        for question: Question
    ) -> QuestionAnswerEvaluation {
        switch question.type {
        case .singleChoice:
            return evaluateSingleChoice(draft)

        case .multipleChoice:
            return evaluateMultipleChoice(
                draft,
                for: question
            )

        case .number:
            return evaluateNumber(draft, for: question)
        }
    }

    private static func evaluateSingleChoice(
        _ draft: QuestionAnswerDraft
    ) -> QuestionAnswerEvaluation {
        guard let optionID = draft.singleChoiceID else {
            return QuestionAnswerEvaluation(
                hasInput: false,
                status: .empty
            )
        }

        return QuestionAnswerEvaluation(
            hasInput: true,
            status: .valid(.singleChoice(optionID))
        )
    }

    private static func evaluateMultipleChoice(
        _ draft: QuestionAnswerDraft,
        for question: Question
    ) -> QuestionAnswerEvaluation {
        let selections = draft.multipleChoiceIDs

        guard !selections.isEmpty else {
            return QuestionAnswerEvaluation(
                hasInput: false,
                status: .empty
            )
        }

        let minimum = question.validation?.minSelections
            ?? (question.validation?.required == true ? 1 : 0)
        let maximum = question.validation?.maxSelections
            ?? question.options?.count
            ?? 1

        guard selections.count >= minimum else {
            return QuestionAnswerEvaluation(
                hasInput: true,
                status: .invalid(
                    selectionMessage(
                        prefix: "Select at least",
                        count: minimum
                    )
                )
            )
        }

        guard selections.count <= maximum else {
            return QuestionAnswerEvaluation(
                hasInput: true,
                status: .invalid(
                    selectionMessage(
                        prefix: "Select no more than",
                        count: maximum
                    )
                )
            )
        }

        return QuestionAnswerEvaluation(
            hasInput: true,
            status: .valid(
                .multipleChoice(Array(selections))
            )
        )
    }

    private static func evaluateNumber(
        _ draft: QuestionAnswerDraft,
        for question: Question
    ) -> QuestionAnswerEvaluation {
        let text = draft.numberText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !text.isEmpty else {
            return QuestionAnswerEvaluation(
                hasInput: false,
                status: .empty
            )
        }

        guard let value = QuestionNumberParser.parse(text) else {
            return QuestionAnswerEvaluation(
                hasInput: true,
                status: .invalid("Enter numbers only.")
            )
        }

        let minimum = question.validation?.min
        let maximum = question.validation?.max

        if let minimum,
           let maximum,
           value < minimum || value > maximum {
            return QuestionAnswerEvaluation(
                hasInput: true,
                status: .invalid(
                    "Input must be between \(minimum.formatted()) and \(maximum.formatted())."
                )
            )
        }

        if let minimum, value < minimum {
            return QuestionAnswerEvaluation(
                hasInput: true,
                status: .invalid(
                    "Input must be at least \(minimum.formatted())."
                )
            )
        }

        if let maximum, value > maximum {
            return QuestionAnswerEvaluation(
                hasInput: true,
                status: .invalid(
                    "Input must be no more than \(maximum.formatted())."
                )
            )
        }

        return QuestionAnswerEvaluation(
            hasInput: true,
            status: .valid(.number(value))
        )
    }

    private static func selectionMessage(
        prefix: String,
        count: Int
    ) -> String {
        let noun = count == 1 ? "option" : "options"
        return "\(prefix) \(count) \(noun)."
    }
}
