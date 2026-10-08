//
//  QuestionAnswerEvaluatorTests.swift
//  Financial Health CheckTests
//

import Testing
@testable import Financial_Health_Check

@Suite("Question answer evaluation")
struct QuestionAnswerEvaluatorTests {
    @Test("An unanswered question has empty answer state")
    func emptyAnswer() {
        let evaluation = QuestionAnswerEvaluator.evaluate(
            QuestionAnswerDraft(),
            for: makeNumberQuestion()
        )

        #expect(evaluation.hasInput == false)

        guard case .empty = evaluation.status else {
            Issue.record("Expected an empty answer.")
            return
        }
    }

    @Test("A valid number produces a number answer")
    func validNumber() {
        var draft = QuestionAnswerDraft()
        draft.numberText = "12"

        let evaluation = QuestionAnswerEvaluator.evaluate(
            draft,
            for: makeNumberQuestion()
        )

        guard case .valid(.number(let value)) = evaluation.status else {
            Issue.record("Expected a valid number answer.")
            return
        }

        #expect(value == 12)
    }

    @Test("A negative number is valid when it is inside the question range")
    func validNegativeNumber() {
        var draft = QuestionAnswerDraft()
        draft.numberText = "-12"

        let evaluation = QuestionAnswerEvaluator.evaluate(
            draft,
            for: makeNumberQuestion(minimum: -20, maximum: 20)
        )

        guard case .valid(.number(let value)) = evaluation.status else {
            Issue.record("Expected a valid negative number answer.")
            return
        }

        #expect(value == -12)
    }

    @Test("Malformed and out-of-range numbers are invalid")
    func invalidNumbers() {
        let cases = [
            (text: "twelve", message: "Enter numbers only."),
            (text: "-1", message: "Input must be between 0 and 36."),
            (text: "37", message: "Input must be between 0 and 36.")
        ]

        for testCase in cases {
            var draft = QuestionAnswerDraft()
            draft.numberText = testCase.text

            let evaluation = QuestionAnswerEvaluator.evaluate(
                draft,
                for: makeNumberQuestion()
            )

            #expect(
                evaluation.invalidMessage == testCase.message
            )
        }
    }

    @Test("Multiple choice enforces its minimum")
    func multipleChoiceMinimum() {
        var draft = QuestionAnswerDraft()
        draft.multipleChoiceIDs = ["savings"]

        let evaluation = QuestionAnswerEvaluator.evaluate(
            draft,
            for: makeMultipleChoiceQuestion()
        )

        #expect(
            evaluation.invalidMessage
                == "Select at least 2 options."
        )
    }

    @Test("Multiple choice draft refuses selections above its maximum")
    func multipleChoiceMaximum() {
        var draft = QuestionAnswerDraft()
        let didSelectFirstOption = draft.toggleMultipleChoice(
            "savings",
            maximum: 1
        )
        let didSelectSecondOption = draft.toggleMultipleChoice(
            "investments",
            maximum: 1
        )

        #expect(didSelectFirstOption)
        #expect(didSelectSecondOption == false)
        #expect(draft.multipleChoiceIDs == ["savings"])
    }

    private func makeNumberQuestion(
        minimum: Double = 0,
        maximum: Double = 36
    ) -> Question {
        Question(
            id: "emergency_fund",
            title: "Emergency fund",
            description: nil,
            type: .number,
            options: nil,
            validation: QuestionValidation(
                required: true,
                min: minimum,
                max: maximum,
                minSelections: nil,
                maxSelections: nil
            )
        )
    }

    private func makeMultipleChoiceQuestion() -> Question {
        Question(
            id: "accounts",
            title: "Accounts",
            description: nil,
            type: .multipleChoice,
            options: [
                QuestionOption(
                    id: "savings",
                    title: "Savings"
                ),
                QuestionOption(
                    id: "investments",
                    title: "Investments"
                )
            ],
            validation: QuestionValidation(
                required: true,
                min: nil,
                max: nil,
                minSelections: 2,
                maxSelections: 2
            )
        )
    }
}
