//
//  AnswerEncodingTests.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 5. 10. 2026..
//

import Foundation
import Testing
@testable import Financial_Health_Check

@Suite("Answer encoding")
@MainActor
struct AnswerEncodingTests {
    @Test("Encodes a single-choice answer as a string")
    func encodesSingleChoice() throws {
        let request = SessionRequest(
            questionID: "risk",
            answer: .singleChoice("high")
        )

        let json = try encodeAsDictionary(request)

        #expect(json["questionId"] as? String == "risk")
        #expect(json["answer"] as? String == "high")
    }

    @Test("Encodes a multiple-choice answer as an array")
    func encodesMultipleChoice() throws {
        let request = SessionRequest(
            questionID: "goals",
            answer: .multipleChoice([
                "retirement",
                "home"
            ])
        )

        let json = try encodeAsDictionary(request)

        #expect(json["questionId"] as? String == "goals")
        #expect(
            json["answer"] as? [String]
            == ["retirement", "home"]
        )
    }

    @Test("Encodes a number answer as a JSON number")
    func encodesNumber() throws {
        let request = SessionRequest(
            questionID: "monthly_savings",
            answer: .number(500)
        )

        let json = try encodeAsDictionary(request)
        let number = try #require(json["answer"] as? NSNumber)

        #expect(number.doubleValue == 500)
    }

    @Test("Encodes a skipped answer as JSON null")
    func encodesSkippedAnswer() throws {
        let request = SessionRequest(
            questionID: "optional_question",
            answer: .skipped
        )

        let json = try encodeAsDictionary(request)

        #expect(json["questionId"] as? String == "optional_question")
        #expect(json["answer"] is NSNull)
    }

    private func encodeAsDictionary(
        _ request: SessionRequest
    ) throws -> [String: Any] {
        let data = try JSONEncoder().encode(request)

        // JSONEncoder.encode makes JSON properly but its gonna be hard to inspect it; we use JSONSrialization jere so that we can later type simply json["answer"]
        // In other words, this turns the encoded bytes back into test-friendly Foundation collections without changing the JSON being tested.
        return try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }
}
