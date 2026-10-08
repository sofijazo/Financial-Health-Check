//
//  HealthCheckManager.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 4. 10. 2026..
//

//  manager (view model) keeps track of the app state (error, loading or regular) and implements the start, restore, submit, reconcile, restart, and clear actions

import Foundation
import Combine

final class HealthCheckManager: ObservableObject {
    // published -> so that that the ui is redrawn whenever any of these values change
    // private(set) -> private setter since objects outside of the class shouldnt be allowed to write over the values (they can read them though)
    @Published private(set) var phase: HealthCheckPhase = .idle
    @Published private(set) var isLoading = false
    @Published private(set) var issue: HealthCheckIssue?
    
    private(set) var sessionID: UUID?

    // injected dependencies
    private let api: any HealthCheckAPI
    private let defaults: UserDefaults
    private let sessionIDKey: String // we have both sessionID and sessionIDKey bc UserDefaults requires Strings

    init(
        api: any HealthCheckAPI = APIClient(),
        defaults: UserDefaults = .standard,
        sessionIDKey: String = "activeHealthCheckSessionID"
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
        // checks that its the question phase and that question exists (is not nil)
        guard case .question(let question, _) = phase else { return nil }
        return question
    }

    var completedResult: Result? {
        // checks that its the result phase and that result exists (is not nil)
        guard case .completed(let result, _) = phase else { return nil }
        return result
    }

    var currentProgress: Progress? {
        switch phase {
        case .idle:
            return nil

        case .question(_, let progress), .completed(_, let progress):
            return progress

        }
    }

    func restoreIfNeeded() async {
        // requests own loading state and we check that one is not already in motion this way so that we dont end up with race conditions
        guard !isLoading else { return }
        guard let sessionID else { // make sure that session id exists otherwise return to the IntroView
            phase = .idle
            return
        }

        await loadSession(sessionID)
    }

    func startOrResume() async {
        guard !isLoading else { return }

        let id = loadOrCreateSessionID(startNewSession: false)
        
        await loadSession(id)
    }

    func submit(_ answer: Answer) async {
        guard !isLoading else {
            return
        }

        guard let sessionID else {
            issue = HealthCheckIssue(
                recovery: .startNewSession, message: "There is no active session saved. Restart."
            )
            return
        }

        guard case .question(let question, _) = phase else {
            issue = HealthCheckIssue(
                recovery: .startNewSession, message: "Could not find the question. No question saved. Restart."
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

    // to be used after an ambiguous submission failure
    func reconcileSession() async {
        guard !isLoading else {
            return
        }

        guard let sessionID else {
            issue = HealthCheckIssue(
                recovery: .startNewSession, message: "There is no active session."
            )
            return
        }

        // ask what the server currently has instead of resending an answer it may already have accepted
        await loadSession(sessionID)
    }

    // makes a new id for when the user restarts
    func startNewSession() async {
        guard !isLoading else {
            return
        }

        let newID = loadOrCreateSessionID(startNewSession: true)

        phase = .idle
        issue = nil

        await loadSession(newID)
    }

    // used when the user clicks "finish"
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

    // accounts for the loading and error handling around a request
    private func performRequest(for sessionID: UUID, request: () async throws -> SessionResponse) async {
        guard !isLoading else { // return if still loading
            return
        }

        isLoading = true    // start loading
        issue = nil         // remove any issues

        // stop loading once you exit the function
        defer {
            isLoading = false
        }

        do {
            let response = try await request()
            // only publish server data after the related fields have been checked as one complete state
            phase = try response.validatedPhase(expectedSessionID: sessionID)
        } catch {
            issue = HealthCheckErrorMapper.map(error)
        }
    }

    private func loadOrCreateSessionID(startNewSession: Bool) -> UUID {
        // id not found/cant be decoded/new session initaiated -> make new one
        if startNewSession || defaults.string(forKey: sessionIDKey).flatMap(UUID.init(uuidString:)) == nil  { // flatMap applies an operation on all non-nil values; the operation is make a UUID out of a uuidString
            let newID = UUID()

            sessionID = newID
            defaults.set(newID.uuidString.lowercased(), forKey: sessionIDKey)

            return newID
        }
        
        // its already loaded
        if let sessionID {
            return sessionID
        }else { // load it in
            let storedValue = defaults.string(forKey: sessionIDKey)
            let storedID = UUID(uuidString: storedValue!)
            return storedID!
        }
    }
}
