//
//  SessionResponseTests.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 5. 10. 2026..
//

import Foundation
import Testing
@testable import Financial_Health_Check

@Suite("Session response decoding") //"Session response decoding" is shown in the navigator for the set of session response tests; all the tests below belong to this suite
struct SessionResponseTests {
    @Test("Decodes an in-progress session")
    func decodesInProgressSession() throws {
        let json = """
        {
          "sessionId": "e3b0c442-98fc-4e1e-8a1c-3b2f8f9a9d21",
          "status": "in_progress",
          "question": {
            "id": "emergency_fund",
            "title": "How many months of expenses can your emergency fund cover?",
            "description": "Think about accessible money.",
            "type": "number",
            "validation": {
              "required": true,
              "min": 0,
              "max": 36
            }
          },
          "progress": {
            "current": 2,
            "total": 5
          }
        }
        """

        let response = try JSONDecoder().decode(SessionResponse.self, from: Data(json.utf8))

        #expect(response.sessionID == Fixtures.sessionID)
        #expect(response.status == .inProgress)
        #expect(response.progress == Progress(current: 2, total: 5))
        #expect(response.result == nil)

        let question = try #require(response.question)

        #expect(question.id == "emergency_fund")
        #expect(question.type == .number)
        #expect(question.validation?.required == true)
        #expect(question.validation?.min == 0)
        #expect(question.validation?.max == 36)
    }

    @Test("Decodes a completed session")
    func decodesCompletedSession() throws {
        let json = """
        {
          "sessionId": "e3b0c442-98fc-4e1e-8a1c-3b2f8f9a9d21",
          "status": "completed",
          "result": {
            "score": 78,
            "category": "good"
          },
          "progress": {
            "current": 5,
            "total": 5
          }
        }
        """

        let response = try JSONDecoder().decode(SessionResponse.self, from: Data(json.utf8))

        #expect(response.status == .completed)
        #expect(response.question == nil)
        #expect(response.result?.score == 78)
        #expect(response.result?.category == .good)
    }

    @Test("Rejects an unknown question type")
    func rejectsUnknownQuestionType() {
        let json = """
        {
          "sessionId": "e3b0c442-98fc-4e1e-8a1c-3b2f8f9a9d21",
          "status": "in_progress",
          "question": {
            "id": "unknown",
            "title": "Unknown",
            "type": "slider"
          },
          "progress": {
            "current": 1,
            "total": 5
          }
        }
        """

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(SessionResponse.self, from: Data(json.utf8))
        }
    }

    @Test("Decodes a structured API error")
    func decodesAPIError() throws {
        let json = """
        {
          "error": "VALIDATION_ERROR",
          "field": "investment_goals",
          "message": "This question is required."
        }
        """

        let error = try JSONDecoder().decode(APIErrorResponse.self, from: Data(json.utf8))

        #expect(error.error == "VALIDATION_ERROR")
        #expect(error.field == "investment_goals")
        #expect(error.message == "This question is required.")
    }
}
