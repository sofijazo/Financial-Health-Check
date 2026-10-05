//
//  APIClientTests.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 5. 10. 2026..
//

import Foundation
import Testing
@testable import Financial_Health_Check

@Suite("API client", .serialized)
struct APIClientTests {
    @Test("Start request uses correct endpoint and method")
    func constructsStartRequest() async throws {
        let sessionID = Fixtures.sessionID
        var receivedRequest: URLRequest?

        URLProtocolStub.handler = { request in
            receivedRequest = request

            let response = HTTPURLResponse(
                url: try #require(request.url),
                statusCode: 200,
                httpVersion: nil,
                headerFields: [
                    "Content-Type": "application/json"
                ]
            )!

            let data = Data(
                """
                {
                  "sessionId": "\(sessionID.uuidString.lowercased())",
                  "status": "in_progress",
                  "question": {
                    "id": "investment_dependency",
                    "title": "How dependent are you?",
                    "type": "single_choice",
                    "options": [
                      {
                        "id": "high",
                        "title": "Highly dependent"
                      }
                    ],
                    "validation": {
                      "required": true
                    }
                  },
                  "progress": {
                    "current": 1,
                    "total": 5
                  }
                }
                """.utf8
            )

            return (response, data)
        }

        defer {
            URLProtocolStub.handler = nil
        }

        let client = makeClient()

        _ = try await client.startOrResume(
            sessionID: sessionID
        )

        let request = try #require(receivedRequest)

        #expect(request.httpMethod == "POST")

        #expect(
            request.url?.path
            == "/health-check/v1/sessions/\(sessionID.uuidString.lowercased())"
        )

        #expect(
            request.value(
                forHTTPHeaderField: "Accept"
            ) == "application/json"
        )

        #expect(request.httpBody == nil)
    }

    @Test("Submission sends expected JSON body")
    func constructsSubmissionRequest() async throws {
        let sessionID = Fixtures.sessionID
        var receivedRequest: URLRequest?

        URLProtocolStub.handler = { request in
            receivedRequest = request

            let response = HTTPURLResponse(
                url: try #require(request.url),
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!

            let data = Data(
                """
                {
                  "sessionId": "\(sessionID.uuidString.lowercased())",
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
                """.utf8
            )

            return (response, data)
        }

        defer {
            URLProtocolStub.handler = nil
        }

        let client = makeClient()

        _ = try await client.submit(
            sessionID: sessionID,
            questionID: "investment_dependency",
            answer: .singleChoice("high")
        )

        let request = try #require(receivedRequest)

        #expect(request.httpMethod == "POST")

        #expect(
            request.url?.path
            == "/health-check/v1/sessions/\(sessionID.uuidString.lowercased())/submission"
        )

        #expect(
            request.value(
                forHTTPHeaderField: "Content-Type"
            ) == "application/json"
        )

        let body = try #require(request.httpBody)

        let json = try #require(
            JSONSerialization.jsonObject(
                with: body
            ) as? [String: Any]
        )

        #expect(
            json["questionId"] as? String
            == "investment_dependency"
        )

        #expect(
            json["answer"] as? String
            == "high"
        )
    }

    @Test("Non-success status throws structured HTTP error")
    func throwsHTTPError() async throws {
        URLProtocolStub.handler = { request in
            let response = HTTPURLResponse(
                url: try #require(request.url),
                statusCode: 422,
                httpVersion: nil,
                headerFields: nil
            )!

            let data = Data(
                """
                {
                  "error": "VALIDATION_ERROR",
                  "field": "investment_dependency",
                  "message": "Select an answer."
                }
                """.utf8
            )

            return (response, data)
        }

        defer {
            URLProtocolStub.handler = nil
        }

        let client = makeClient()

        do {
            _ = try await client.submit(
                sessionID: Fixtures.sessionID,
                questionID: "investment_dependency",
                answer: .multipleChoice([])
            )

            Issue.record("Expected HTTPError to be thrown.")
        } catch let error as HTTPError {
            #expect(error.statusCode == 422)
            #expect(error.response?.error == "VALIDATION_ERROR")
            #expect(error.response?.field == "investment_dependency")
            #expect(error.response?.message == "Select an answer.")
        } catch {
            Issue.record(
                "Expected HTTPError, received \(error)."
            )
        }
    }

    private func makeClient() -> APIClient {
        let configuration = URLSessionConfiguration.ephemeral

        configuration.protocolClasses = [
            URLProtocolStub.self
        ]

        let session = URLSession(
            configuration: configuration
        )

        return APIClient(
            baseURL: URL(
                string: "https://example.com"
            )!,
            urlSession: session
        )
    }
}
