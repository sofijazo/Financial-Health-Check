//
//  FakeAPIClient.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 5. 10. 2026..
//

import Foundation
@testable import Financial_Health_Check

@MainActor
class FakeAPIClient: HealthCheckAPI {
    //instead of writting "(UUID) throws -> SessionResponse" each time, now you can just write StartHandler
    typealias StartHandler =
        (UUID) throws -> SessionResponse

    typealias SubmitHandler =
        (UUID, String, Answer) throws -> SessionResponse

    var startHandler: StartHandler
    var submitHandler: SubmitHandler

    // this is a spy -> it records all the data passed to a func
    private(set) var startedSessionIDs: [UUID] = []

    private(set) var submissions: [
        (
            sessionID: UUID,
            questionID: String,
            answer: Answer
        )
    ] = []

    init(
        startHandler: @escaping StartHandler,
        submitHandler: @escaping SubmitHandler = {
            _, _, _ in
            fatalError("No submit handler configured.")
        }
    ) {
        self.startHandler = startHandler
        self.submitHandler = submitHandler
    }

    func startOrResume(
        sessionID: UUID
    ) async throws -> SessionResponse {
        startedSessionIDs.append(sessionID)
        return try startHandler(sessionID)
    }

    func submit(
        sessionID: UUID,
        questionID: String,
        answer: Answer
    ) async throws -> SessionResponse {
        submissions.append(
            (
                sessionID: sessionID,
                questionID: questionID,
                answer: answer
            )
        )

        return try submitHandler(
            sessionID,
            questionID,
            answer
        )
    }
}

func makeIsolatedDefaults() -> (
    defaults: UserDefaults,
    suiteName: String
) {
    let suiteName = "FinancialHealthCheckTests.\(UUID())"

    let defaults = UserDefaults(suiteName: suiteName)!

    defaults.removePersistentDomain(forName: suiteName)
    
    // its important to have the suite name too bc Swift Tests are ran concurrently so they can overwrite each other therwise
    return (defaults, suiteName)
}
