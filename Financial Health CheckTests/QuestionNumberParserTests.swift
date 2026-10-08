//
//  QuestionNumberParserTests.swift
//  Financial Health CheckTests
//

import Testing
@testable import Financial_Health_Check

@Suite("Question number parsing")
struct QuestionNumberParserTests {
    @Test("Parses a decimal number")
    func parsesDecimalNumber() {
        #expect(
            QuestionNumberParser.parse(
                " 125.50 ",
                decimalSeparator: "."
            ) == 125.5
        )
    }

    @Test("Parses the current locale's decimal separator")
    func parsesCommaDecimalSeparator() {
        #expect(
            QuestionNumberParser.parse(
                "12,5",
                decimalSeparator: ","
            ) == 12.5
        )
    }

    @Test("Parses a number with a leading minus sign")
    func parsesNegativeNumber() {
        #expect(
            QuestionNumberParser.parse(
                "-12.5",
                decimalSeparator: "."
            ) == -12.5
        )

        #expect(
            QuestionNumberParser.parse(
                "-12,5",
                decimalSeparator: ","
            ) == -12.5
        )
    }

    @Test(
        "Rejects text and malformed numbers",
        arguments: [
            "hello",
            "12 pounds",
            "1e3",
            "NaN",
            "1.2.3",
            "-",
            "--12",
            "+-12"
        ]
    )
    func rejectsInvalidNumber(_ text: String) {
        #expect(
            QuestionNumberParser.parse(
                text,
                decimalSeparator: "."
            ) == nil
        )
    }
}
