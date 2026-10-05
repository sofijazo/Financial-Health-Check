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
}
