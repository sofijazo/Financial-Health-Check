//
//  HealthCheckManager.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 4. 10. 2026..
//

import Foundation
import Combine

// manager (view model)
@MainActor // it has to be on the main thread bc it interacts with the ui (waiting on the server is suspended in async task so its ok)
final class HealthCheckManager: ObservableObject {
    // published ensures that the ui is redrawn whenever any of these values change
    //private(set) means private setter so objects outside of the class cant write over the values but they can read tghem
    @Published private(set) var phase: HealthCheckPhase = .idle
    @Published private(set) var isLoading = false
    @Published private(set) var issue: HealthCheckIssue?
    @Published private(set) var sessionID: UUID?

    private let api: any HealthCheckAPI
    private let defaults: UserDefaults
    private let sessionIDKey: String // we have both sessionID and sessionIDKey bc UserDefaults requires Strings

    init(
        // to make the warning go away: apiFactory: @autoclosure () -> any HealthCheckAPI = APIClient(),
        api: any HealthCheckAPI = APIClient(),
        defaults: UserDefaults = .standard,
        sessionIDKey: String = "activeHealthCheckSessionID" // returnHere?
    ) {
        self.api = api
        self.defaults = defaults
        self.sessionIDKey = sessionIDKey

        // restore the sessionID if it exists
        if let storedValue = defaults.string(forKey: sessionIDKey), let storedID = UUID(uuidString: storedValue) {
            self.sessionID = storedID
        }
    }

    var currentQuestion: Question? {
        guard case .question(let question, _) = phase else {
            return nil
        }

        return question
    }
    
    var completedResult: Result? {
        guard case .completed(let result, _) = phase else {
            return nil
        }

        return result
    }

    var currentProgress: Progress? {
        switch phase {
        case .idle:
            return nil

        case .question(_, let progress):
            return progress

        case .completed(_, let progress):
            return progress
        }
    }

    func restoreIfNeeded() async {
        guard !isLoading else {
            return
        }

        guard let sessionID else {
            phase = .idle
            return
        }

        await loadSession(sessionID)
    }

    func startOrResume() async {
        guard !isLoading else {
            return
        }

        let id = loadOrCreateSessionID()
        await loadSession(id)
    }

    func submit(_ answer: Answer) async {
        guard !isLoading else {
            return
        }

        guard let sessionID else {
            issue = HealthCheckIssue(
                message: "There is no active session saved. Restart.",
                recovery: .startNewSession
            )
            return
        }

        guard case .question(let question, _) = phase else {
            issue = HealthCheckIssue(
                message: "Could not find the question. No question saved. Restart.",
                recovery: .startNewSession
            )
            return
        }

        await performRequest(for: sessionID) {
            try await api.submit(
                sessionID: sessionID,
                questionID: question.id,
                answer: answer
            )
        }
    }

    // use this after an ambiguous submission failure
    func reconcileSession() async {
        guard !isLoading else {
            return
        }

        guard let sessionID else {
            issue = HealthCheckIssue(
                message: "There is no active session.",
                recovery: .startNewSession
            )
            return
        }

        await loadSession(sessionID)
    }

    // makes a new id for when the user restarts
    func startNewSession() async {
        guard !isLoading else {
            return
        }

        let newID = replaceSessionID()

        phase = .idle
        issue = nil

        await loadSession(newID)
    }

    func clearSession() {
        guard !isLoading else {
            return
        }

        defaults.removeObject(forKey: sessionIDKey)

        sessionID = nil
        phase = .idle
        issue = nil
    }

    func dismissError() {
        issue = nil
    }

    private func loadSession(_ id: UUID) async {
        await performRequest(for: id) {
            try await api.startOrResume(sessionID: id)
        }
    }

    private func performRequest(
        for sessionID: UUID,
        request: () async throws -> SessionResponse
    ) async {
        guard !isLoading else {
            return
        }

        isLoading = true
        issue = nil

        defer {
            isLoading = false
        }

        do {
            let response = try await request()
            phase = try response.validatedPhase(
                expectedSessionID: sessionID
            )
        } catch {
            issue = HealthCheckErrorMapper.map(error)
        }
    }

    private func loadOrCreateSessionID() -> UUID {
        // its already loaded
        if let sessionID {
            return sessionID
        }

        // id saved in defaults, load it in
        if let storedValue = defaults.string(forKey: sessionIDKey),
           let storedID = UUID(uuidString: storedValue) {
            sessionID = storedID
            return storedID
        } else { // no id found, make new one
            return replaceSessionID()
        }
    }

    private func replaceSessionID() -> UUID {
        let newID = UUID()

        sessionID = newID
        defaults.set(newID.uuidString.lowercased(), forKey: sessionIDKey)

        return newID
    }
}
