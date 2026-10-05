//
//  HealthCheckManager.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 4. 10. 2026..
//

import Foundation
import Combine

// protocol for testing the networking easily (manager only needs these 2 func and should not know about the rest)
protocol HealthCheckAPI {
    func startOrResume(
        sessionID: UUID
    ) async throws -> SessionResponse

    func submit(
        sessionID: UUID,
        questionID: String,
        answer: Answer
    ) async throws -> SessionResponse
}

extension APIClient: HealthCheckAPI {} // APIClient necssarely has these 2 func?

// Application state for checking that the server response is valid?
enum HealthCheckPhase: Equatable {
    case idle
    case question(Question, Progress)
    case completed(Result, Progress)
}

enum SessionResponseValidationError: LocalizedError {
    case mismatchedSession(expected: UUID, received: UUID)
    case invalidProgress
    case missingQuestion
    case unexpectedResult
    case missingResult
    case unexpectedQuestion

    var errorDescription: String? {
        switch self {
        case .mismatchedSession:
            return "The server returned a different session then the one we have saved locally."

        case .invalidProgress:
            return "The server returned invalid number of questions or progress within the questionnaire."

        case .missingQuestion:
            return "The server did not include the current question."

        case .unexpectedResult:
            return "The server returned a result before the session was completed."

        case .missingResult:
            return "The completed session did not include a result."

        case .unexpectedQuestion:
            return "The completed session unexpectedly included another question."
        }
    }
}

//response validation - make sure ids match, questionnaire num and progress make sense and that the phase matches the parameters received
extension SessionResponse {
    func validatedPhase(expectedSessionID: UUID) throws -> HealthCheckPhase {
        // first check if the id we have is the one that is stored; throw an error if not
        guard sessionID == expectedSessionID else {
            throw SessionResponseValidationError.mismatchedSession(
                expected: expectedSessionID,
                received: sessionID
            )
        }

        //invalid num of questions or progress
        guard progress.current >= 0, progress.total >= 0, progress.current <= progress.total else {
            throw SessionResponseValidationError.invalidProgress
        }

        // makes sure that the phase correspons correctly to weather or not the question and result fileds are nil
        switch status {
        case .inProgress:
            guard let question else {
                throw SessionResponseValidationError.missingQuestion
            }

            guard result == nil else {
                throw SessionResponseValidationError.unexpectedResult
            }

            return .question(question, progress)

        case .completed:
            guard let result else {
                throw SessionResponseValidationError.missingResult
            }

            guard question == nil else {
                throw SessionResponseValidationError.unexpectedQuestion
            }

            return .completed(result, progress)
        }
    }
}

// manager (view model)
@MainActor // it has to be on the main thread bc it interacts with teh ui (waiting on the server is suspended in async task so its ok)
final class HealthCheckManager: ObservableObject {
    // published ensures that the ui is redrawn whenever any of these values change
    //private(set) means private setter so objects outside of the class cant write over the values but they can read tghem
    @Published private(set) var phase: HealthCheckPhase = .idle
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var shouldOfferNewSessionRecovery = false
    @Published private(set) var sessionID: UUID?

    private let api: any HealthCheckAPI
    private let defaults: UserDefaults
    private let sessionIDKey: String

    init(
        // to make the warning go away: apiFactory: @autoclosure () -> any HealthCheckAPI = APIClient(),
        api: any HealthCheckAPI = APIClient(),
        defaults: UserDefaults = .standard,
        sessionIDKey: String = "activeHealthCheckSessionID"
    ) {
        self.api = api
        self.defaults = defaults
        self.sessionIDKey = sessionIDKey

        // restore the sessionID if it exists
        if let storedValue = defaults.string(forKey: sessionIDKey),
           let storedID = UUID(uuidString: storedValue) {
            self.sessionID = storedID
        }
    }

    var currentQuestion: Question? {
        guard case .question(let question, _) = phase else {
            return nil
        }

        return question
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

    var completedResult: Result? {
        guard case .completed(let result, _) = phase else {
            return nil
        }

        return result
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
            errorMessage = "There is no active session saved. Restart."
            return
        }

        guard case .question(let question, _) = phase else {
            errorMessage = "Could not find the question. No question saved. Restart"
            return
        }

        isLoading = true
        errorMessage = nil
        shouldOfferNewSessionRecovery = false

        defer {
            isLoading = false
        }

        do {
            let response = try await api.submit(
                sessionID: sessionID,
                questionID: question.id,
                answer: answer
            )

            phase = try response.validatedPhase(expectedSessionID: sessionID)
        } catch is CancellationError { // are these really all the errors
            return
        } catch let error as URLError where error.code == .cancelled {
            return
        } catch {
            handle(error)
        }
    }

    // use this after an ambiguous submission failure
    func reconcileSession() async {
        guard !isLoading else {
            return
        }

        guard let sessionID else {
            errorMessage = "There is no active session."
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
        errorMessage = nil
        shouldOfferNewSessionRecovery = false

        await loadSession(newID)
    }

    func clearSession() {
        guard !isLoading else {
            return
        }

        defaults.removeObject(forKey: sessionIDKey)

        sessionID = nil
        phase = .idle
        errorMessage = nil
        shouldOfferNewSessionRecovery = false
    }

    func dismissError() {
        errorMessage = nil
        shouldOfferNewSessionRecovery = false
    }

    private func loadSession(_ id: UUID) async {
        guard !isLoading else {
            return
        }

        isLoading = true
        errorMessage = nil
        shouldOfferNewSessionRecovery = false

        defer {
            isLoading = false
        }

        do {
            let response = try await api.startOrResume(
                sessionID: id
            )

            phase = try response.validatedPhase(
                expectedSessionID: id
            )
        } catch is CancellationError {
            return
        } catch let error as URLError where error.code == .cancelled {
            return
        } catch {
            handle(error)
        }
    }

    private func loadOrCreateSessionID() -> UUID {
        if let sessionID {
            return sessionID
        }

        if let storedValue = defaults.string(forKey: sessionIDKey),
           let storedID = UUID(uuidString: storedValue) {
            sessionID = storedID
            return storedID
        } else {
            return replaceSessionID()
        }
    }

    private func replaceSessionID() -> UUID {
        let newID = UUID()

        defaults.set(newID.uuidString.lowercased(), forKey: sessionIDKey)
        sessionID = newID

        return newID
    }

    private func handle(_ error: Error) {
        if let httpError = error as? HTTPError {
            handle(httpError)
            return
        }

        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet:
                errorMessage = "You appear to be offline. Check your connection and try again."

            case .timedOut:
                errorMessage = "The request took too long. Please try again."

            default:
                errorMessage = urlError.localizedDescription
            }

            return
        }

        if error is DecodingError {
            errorMessage = "The server returned an unexpected response."
            return
        }

        errorMessage = error.localizedDescription
    }

    private func handle(_ error: HTTPError) {
        switch error.response?.error {
        case "VALIDATION_ERROR":
            errorMessage = error.response?.message
                ?? "That answer is not valid."

        case "RATE_LIMITED":
            errorMessage = "Too many requests were made. Please wait and try again."

        case "INVALID_QUESTION", "QUESTION_NOT_FOUND":
            errorMessage = "The session changed. Reload the session before trying again."

        case "SESSION_ALREADY_COMPLETED":
            errorMessage = "This assessment has already been completed. Reload the session to view the result."

        case "SESSION_NOT_FOUND":
            errorMessage = "The saved session could not be found. Start a new assessment."
            shouldOfferNewSessionRecovery = true

        case "INVALID_SESSION_ID":
            errorMessage = "The saved session ID is invalid."
            shouldOfferNewSessionRecovery = true

        default:
            errorMessage = error.localizedDescription
        }
    }
}
