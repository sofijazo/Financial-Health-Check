//
//  HealthCheckManagerTests.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 5. 10. 2026..
//

import Foundation
import Testing
@testable import Financial_Health_Check

@Suite("Health check manager")
struct HealthCheckManagerTests {
    @Test("Starts a session and persists its ID")
    @MainActor
    func startsAndPersistsSession() async {
        let storage = makeIsolatedDefaults()

        // remember to always do this when you use fake userdefaults in a func
        defer {
            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }

        let api = FakeAPIClient(
            startHandler: { sessionID in
                Fixtures.inProgressResponse(
                    sessionID: sessionID
                )
            }
        )

        let manager = HealthCheckManager(
            api: api,
            defaults: storage.defaults
        )

        await manager.startOrResume()

        let sessionID = try? #require(
            manager.sessionID
        )

        #expect(sessionID != nil)
        #expect(manager.currentQuestion?.id == "investment_dependency")
        #expect(manager.currentProgress == Progress(current: 1, total: 5))
        #expect(manager.isLoading == false)
        #expect(manager.errorMessage == nil)
        #expect(api.startedSessionIDs == [sessionID])

        let persistedValue = storage.defaults.string(
            forKey: "activeHealthCheckSessionID"
        )

        #expect(
            persistedValue
            == sessionID?.uuidString.lowercased()
        )
    }

    @Test("Restores an existing session")
    @MainActor
    func restoresExistingSession() async {
        let storage = makeIsolatedDefaults()

        defer {
            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }

        storage.defaults.set(
            Fixtures.sessionID.uuidString,
            forKey: "activeHealthCheckSessionID"
        )

        let api = FakeAPIClient(
            startHandler: { sessionID in
                Fixtures.inProgressResponse(
                    sessionID: sessionID
                )
            }
        )

        let manager = HealthCheckManager(
            api: api,
            defaults: storage.defaults
        )

        await manager.restoreIfNeeded()

        #expect(manager.sessionID == Fixtures.sessionID)
        #expect(api.startedSessionIDs == [Fixtures.sessionID])
        #expect(manager.currentQuestion?.id == "investment_dependency")
    }

    @Test("Does nothing when there is no saved session to restore")
    @MainActor
    func noSavedSessionRemainsIdle() async {
        let storage = makeIsolatedDefaults()

        defer {
            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }

        let api = FakeAPIClient(
            startHandler: { sessionID in
                Fixtures.inProgressResponse(
                    sessionID: sessionID
                )
            }
        )

        let manager = HealthCheckManager(
            api: api,
            defaults: storage.defaults
        )

        await manager.restoreIfNeeded()

        #expect(manager.phase == .idle)
        #expect(api.startedSessionIDs.isEmpty)
    }

    @Test("Submits answer for the current question")
    @MainActor
    func submitsCurrentQuestion() async {
        let storage = makeIsolatedDefaults()

        defer {
            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }

        let api = FakeAPIClient(
            startHandler: { sessionID in
                Fixtures.inProgressResponse(
                    sessionID: sessionID
                )
            },
            submitHandler: {
                sessionID,
                questionID,
                answer in

                Fixtures.completedResponse(
                    sessionID: sessionID
                )
            }
        )

        let manager = HealthCheckManager(
            api: api,
            defaults: storage.defaults
        )

        await manager.startOrResume()
        await manager.submit(.singleChoice("high"))

        #expect(api.submissions.count == 1)

        let submission = api.submissions[0]

        #expect(
            submission.questionID
            == "investment_dependency"
        )

        switch submission.answer {
        case .singleChoice(let optionID):
            #expect(optionID == "high")

        default:
            Issue.record(
                "Expected a single-choice answer."
            )
        }

        // its not completed yet tho
        #expect(manager.completedResult?.score == 78)
        #expect(manager.completedResult?.category == .good)
        #expect(manager.isLoading == false)
    }

    @Test("Submission error preserves current question")
    @MainActor
    func submissionErrorPreservesQuestion() async {
        let storage = makeIsolatedDefaults()

        defer {
            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }

        let api = FakeAPIClient(
            startHandler: { sessionID in
                Fixtures.inProgressResponse(
                    sessionID: sessionID
                )
            },
            submitHandler: {
                _, _, _ in

                throw HTTPError(
                    statusCode: 422,
                    response: APIErrorResponse(
                        error: "VALIDATION_ERROR",
                        field: "investment_dependency",
                        message: "Select an answer."
                    ),
                    rawBody: ""
                )
            }
        )

        let manager = HealthCheckManager(
            api: api,
            defaults: storage.defaults
        )

        await manager.startOrResume()
        await manager.submit(.singleChoice("high"))

        #expect(
            manager.currentQuestion?.id
            == "investment_dependency"
        )

        #expect(
            manager.errorMessage
            == "Select an answer."
        )

        #expect(manager.isLoading == false)
        #expect(manager.completedResult == nil)
    }

    @Test("Starting again replaces the session ID")
    @MainActor
    func startsNewSession() async {
        let storage = makeIsolatedDefaults()

        defer {
            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }

        let api = FakeAPIClient(
            startHandler: { sessionID in
                Fixtures.inProgressResponse(
                    sessionID: sessionID
                )
            }
        )

        let manager = HealthCheckManager(
            api: api,
            defaults: storage.defaults
        )

        await manager.startOrResume()

        let firstID = manager.sessionID

        await manager.startNewSession()

        let secondID = manager.sessionID

        #expect(firstID != nil)
        #expect(secondID != nil)
        #expect(firstID != secondID)
        #expect(api.startedSessionIDs.count == 2)

        #expect(
            storage.defaults.string(
                forKey: "activeHealthCheckSessionID"
            )
            == secondID?.uuidString.lowercased()
        )
    }

    @Test("Restores an already-completed session")
    @MainActor
    func restoresCompletedSession() async {
        let storage = makeIsolatedDefaults()

        defer {
            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }

        storage.defaults.set(
            Fixtures.sessionID.uuidString,
            forKey: "activeHealthCheckSessionID"
        )

        let api = FakeAPIClient(
            startHandler: { sessionID in
                Fixtures.completedResponse(
                    sessionID: sessionID
                )
            }
        )

        let manager = HealthCheckManager(
            api: api,
            defaults: storage.defaults
        )

        await manager.restoreIfNeeded()

        #expect(manager.sessionID == Fixtures.sessionID)
        #expect(manager.currentQuestion == nil)
        #expect(manager.completedResult == Result(
            score: 78,
            category: .good
        ))
        #expect(manager.currentProgress == Progress(
            current: 5,
            total: 5
        ))
        #expect(manager.errorMessage == nil)
    }

    @Test("Reconciles session after an ambiguous submission failure")
    @MainActor
    func reconcilesAfterSubmissionFailure() async {
        let storage = makeIsolatedDefaults()

        defer {
            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }

        var startCallCount = 0

        let api = FakeAPIClient(
            startHandler: { sessionID in
                startCallCount += 1

                if startCallCount == 1 {
                    return Fixtures.inProgressResponse(
                        sessionID: sessionID
                    )
                }

                return Fixtures.completedResponse(
                    sessionID: sessionID
                )
            },
            submitHandler: { _, _, _ in
                throw URLError(.timedOut)
            }
        )

        let manager = HealthCheckManager(
            api: api,
            defaults: storage.defaults
        )

        await manager.startOrResume()
        await manager.submit(.singleChoice("high"))

        #expect(manager.currentQuestion != nil)
        #expect(
            manager.errorMessage
            == "The request took too long. Please try again."
        )

        await manager.reconcileSession()

        #expect(api.startedSessionIDs.count == 2)
        #expect(manager.completedResult?.score == 78)
        #expect(manager.errorMessage == nil)
        #expect(manager.isLoading == false)
    }

    @Test("Replaces an invalid persisted session ID when starting")
    @MainActor
    func replacesInvalidPersistedSessionID() async {
        let storage = makeIsolatedDefaults()

        defer {
            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }

        storage.defaults.set(
            "not-a-uuid",
            forKey: "activeHealthCheckSessionID"
        )

        let api = FakeAPIClient(
            startHandler: { sessionID in
                Fixtures.inProgressResponse(
                    sessionID: sessionID
                )
            }
        )

        let manager = HealthCheckManager(
            api: api,
            defaults: storage.defaults
        )

        #expect(manager.sessionID == nil)

        await manager.restoreIfNeeded()

        #expect(manager.phase == .idle)
        #expect(api.startedSessionIDs.isEmpty)

        await manager.startOrResume()

        guard let replacementID = manager.sessionID else {
            Issue.record("Expected a replacement session ID.")
            return
        }

        #expect(api.startedSessionIDs == [replacementID])
        #expect(
            storage.defaults.string(
                forKey: "activeHealthCheckSessionID"
            ) == replacementID.uuidString.lowercased()
        )
    }

    @Test("Submitting without a session reports a local error")
    @MainActor
    func rejectsSubmissionWithoutSession() async {
        let storage = makeIsolatedDefaults()

        defer {
            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }

        let api = FakeAPIClient(
            startHandler: { sessionID in
                Fixtures.inProgressResponse(
                    sessionID: sessionID
                )
            }
        )

        let manager = HealthCheckManager(
            api: api,
            defaults: storage.defaults
        )

        await manager.submit(.singleChoice("high"))

        #expect(api.submissions.isEmpty)
        #expect(
            manager.errorMessage
            == "There is no active session saved. Restart."
        )
        #expect(manager.isLoading == false)
    }

    @Test("Submitting without a current question reports a local error")
    @MainActor
    func rejectsSubmissionWithoutQuestion() async {
        let storage = makeIsolatedDefaults()

        defer {
            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }

        storage.defaults.set(
            Fixtures.sessionID.uuidString,
            forKey: "activeHealthCheckSessionID"
        )

        let api = FakeAPIClient(
            startHandler: { sessionID in
                Fixtures.inProgressResponse(
                    sessionID: sessionID
                )
            }
        )

        let manager = HealthCheckManager(
            api: api,
            defaults: storage.defaults
        )

        await manager.submit(.singleChoice("high"))

        #expect(api.submissions.isEmpty)
        #expect(
            manager.errorMessage
            == "Could not find the question. No question saved. Restart"
        )
        #expect(manager.isLoading == false)
    }

    @Test("Cancellation clears loading without showing an error")
    @MainActor
    func cancellationDoesNotShowError() async {
        let storage = makeIsolatedDefaults()

        defer {
            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }

        let api = FakeAPIClient(
            startHandler: { _ in
                throw CancellationError()
            }
        )

        let manager = HealthCheckManager(
            api: api,
            defaults: storage.defaults
        )

        await manager.startOrResume()

        #expect(manager.phase == .idle)
        #expect(manager.errorMessage == nil)
        #expect(manager.isLoading == false)
    }

    @Test("Submission cancellation preserves the current question")
    @MainActor
    func submissionCancellationPreservesQuestion() async {
        let storage = makeIsolatedDefaults()

        defer {
            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }

        let api = FakeAPIClient(
            startHandler: { sessionID in
                Fixtures.inProgressResponse(
                    sessionID: sessionID
                )
            },
            submitHandler: { _, _, _ in
                throw CancellationError()
            }
        )

        let manager = HealthCheckManager(
            api: api,
            defaults: storage.defaults
        )

        await manager.startOrResume()
        await manager.submit(.singleChoice("high"))

        #expect(manager.currentQuestion?.id == "investment_dependency")
        #expect(manager.completedResult == nil)
        #expect(manager.errorMessage == nil)
        #expect(manager.isLoading == false)
    }

    @Test("Maps known server errors to user-facing messages")
    @MainActor
    func mapsKnownServerErrors() async {
        let cases = [
            ServerErrorCase(
                statusCode: 429,
                code: "RATE_LIMITED",
                expectedMessage: "Too many requests were made. Please wait and try again."
            ),
            ServerErrorCase(
                statusCode: 400,
                code: "INVALID_QUESTION",
                expectedMessage: "The session changed. Reload the session before trying again."
            ),
            ServerErrorCase(
                statusCode: 400,
                code: "QUESTION_NOT_FOUND",
                expectedMessage: "The session changed. Reload the session before trying again."
            ),
            ServerErrorCase(
                statusCode: 409,
                code: "SESSION_ALREADY_COMPLETED",
                expectedMessage: "This assessment has already been completed. Reload the session to view the result."
            ),
            ServerErrorCase(
                statusCode: 404,
                code: "SESSION_NOT_FOUND",
                expectedMessage: "The saved session could not be found. Start a new assessment."
            ),
            ServerErrorCase(
                statusCode: 400,
                code: "INVALID_SESSION_ID",
                expectedMessage: "The saved session ID is invalid."
            ),
            ServerErrorCase(
                statusCode: 405,
                code: "METHOD_NOT_ALLOWED",
                expectedMessage: "The method sent is not permitted."
            )
        ]

        for testCase in cases {
            let storage = makeIsolatedDefaults()

            let api = FakeAPIClient(
                startHandler: { _ in
                    throw HTTPError(
                        statusCode: testCase.statusCode,
                        response: APIErrorResponse(
                            error: testCase.code,
                            field: nil,
                            message: nil
                        ),
                        rawBody: ""
                    )
                }
            )

            let manager = HealthCheckManager(
                api: api,
                defaults: storage.defaults
            )

            await manager.startOrResume()

            #expect(
                manager.errorMessage == testCase.expectedMessage,
                "Unexpected mapping for \(testCase.code)."
            )
            #expect(
                manager.shouldOfferNewSessionRecovery
                == ["SESSION_NOT_FOUND", "INVALID_SESSION_ID"]
                    .contains(testCase.code)
            )
            #expect(manager.isLoading == false)

            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }
    }

    @Test("Maps common connection errors to user-facing messages")
    @MainActor
    func mapsConnectionErrors() async {
        let cases = [
            ConnectionErrorCase(
                code: .notConnectedToInternet,
                expectedMessage: "You appear to be offline. Check your connection and try again."
            ),
            ConnectionErrorCase(
                code: .timedOut,
                expectedMessage: "The request took too long. Please try again."
            )
        ]

        for testCase in cases {
            let storage = makeIsolatedDefaults()

            let api = FakeAPIClient(
                startHandler: { _ in
                    throw URLError(testCase.code)
                }
            )

            let manager = HealthCheckManager(
                api: api,
                defaults: storage.defaults
            )

            await manager.startOrResume()

            #expect(
                manager.errorMessage == testCase.expectedMessage,
                "Unexpected mapping for \(testCase.code)."
            )
            #expect(manager.isLoading == false)

            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }
    }

    @Test("Maps decoding errors to an understandable message")
    @MainActor
    func mapsDecodingError() async {
        let storage = makeIsolatedDefaults()

        defer {
            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }

        let api = FakeAPIClient(
            startHandler: { _ in
                try JSONDecoder().decode(
                    SessionResponse.self,
                    from: Data("{}".utf8)
                )
            }
        )

        let manager = HealthCheckManager(
            api: api,
            defaults: storage.defaults
        )

        await manager.startOrResume()

        #expect(
            manager.errorMessage
            == "The server returned an unexpected response."
        )
        #expect(manager.isLoading == false)
    }

    @Test("Dismisses a presented error")
    @MainActor
    func dismissesError() async {
        let storage = makeIsolatedDefaults()

        defer {
            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }

        let api = FakeAPIClient(
            startHandler: { _ in
                throw URLError(.timedOut)
            }
        )

        let manager = HealthCheckManager(
            api: api,
            defaults: storage.defaults
        )

        await manager.startOrResume()

        #expect(manager.errorMessage != nil)

        manager.dismissError()

        #expect(manager.errorMessage == nil)
    }

    @Test("Starts a new session after the saved session is missing")
    @MainActor
    func startsNewSessionAfterMissingSessionError() async {
        let storage = makeIsolatedDefaults()

        defer {
            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }

        var requestCount = 0

        let api = FakeAPIClient(
            startHandler: { sessionID in
                requestCount += 1

                if requestCount == 1 {
                    throw HTTPError(
                        statusCode: 404,
                        response: APIErrorResponse(
                            error: "SESSION_NOT_FOUND",
                            field: nil,
                            message: nil
                        ),
                        rawBody: ""
                    )
                }

                return Fixtures.inProgressResponse(
                    sessionID: sessionID
                )
            }
        )

        let manager = HealthCheckManager(
            api: api,
            defaults: storage.defaults
        )

        await manager.startOrResume()

        guard let failedSessionID = manager.sessionID else {
            Issue.record("Expected the failed session ID to be saved.")
            return
        }

        #expect(manager.shouldOfferNewSessionRecovery)
        #expect(manager.errorMessage != nil)

        manager.dismissError()
        await manager.startNewSession()

        guard let replacementID = manager.sessionID else {
            Issue.record("Expected a replacement session ID.")
            return
        }

        #expect(replacementID != failedSessionID)
        #expect(api.startedSessionIDs == [failedSessionID, replacementID])
        #expect(manager.currentQuestion?.id == "investment_dependency")
        #expect(manager.errorMessage == nil)
        #expect(manager.shouldOfferNewSessionRecovery == false)
    }

    @Test("Clearing a session removes all local session state")
    @MainActor
    func clearsSession() async {
        let storage = makeIsolatedDefaults()

        defer {
            storage.defaults.removePersistentDomain(
                forName: storage.suiteName
            )
        }

        let api = FakeAPIClient(
            startHandler: { sessionID in
                Fixtures.completedResponse(
                    sessionID: sessionID
                )
            }
        )

        let manager = HealthCheckManager(
            api: api,
            defaults: storage.defaults
        )

        await manager.startOrResume()

        #expect(manager.completedResult != nil)
        #expect(manager.sessionID != nil)

        manager.clearSession()

        #expect(manager.phase == .idle)
        #expect(manager.sessionID == nil)
        #expect(manager.errorMessage == nil)
        #expect(manager.shouldOfferNewSessionRecovery == false)
        #expect(
            storage.defaults.string(
                forKey: "activeHealthCheckSessionID"
            ) == nil
        )
    }

    private struct ServerErrorCase {
        let statusCode: Int
        let code: String
        let expectedMessage: String
    }

    private struct ConnectionErrorCase {
        let code: URLError.Code
        let expectedMessage: String
    }
}
