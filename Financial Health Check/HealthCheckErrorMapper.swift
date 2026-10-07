//
//  HealthCheckErrorMapper.swift
//  Financial Health Check
//

import Foundation

struct HealthCheckIssue: Equatable {
    enum Recovery: Equatable {
        case retry
        case startNewSession
    }

    let message: String
    let recovery: Recovery
}

enum HealthCheckErrorMapper {
    static func map(_ error: Error) -> HealthCheckIssue? {
        if error is CancellationError {
            return nil
        }

        if let urlError = error as? URLError {
            return map(urlError)
        }

        if let httpError = error as? HTTPError {
            return map(httpError)
        }

        if let validationError = error as? SessionResponseValidationError {
            return HealthCheckIssue(
                message: validationError.errorDescription
                    ?? "The server returned malformed data. Please try again later.",
                recovery: .retry
            )
        }

        if error is DecodingError {
            return HealthCheckIssue(
                message: "The server returned an unexpected response that we can't decode.",
                recovery: .retry
            )
        }

        return HealthCheckIssue(
            message: "There has been an unexpected error. Please try again later.",
            recovery: .retry
        )
    }

    private static func map(_ error: HTTPError) -> HealthCheckIssue {
        switch error.response?.error {
        case "VALIDATION_ERROR":
            return retry(
                error.response?.message
                    ?? "That answer is not valid."
            )

        case "RATE_LIMITED":
            return retry(
                "Too many requests were made. Please wait and try again."
            )

        case "INVALID_QUESTION", "QUESTION_NOT_FOUND":
            return retry(
                "The session changed. Reload the session before trying again."
            )

        case "SESSION_ALREADY_COMPLETED":
            return retry(
                "This assessment has already been completed. Reload the session to view the result."
            )

        case "SESSION_NOT_FOUND":
            return HealthCheckIssue(
                message: "The saved session could not be found. Start a new assessment.",
                recovery: .startNewSession
            )

        case "INVALID_SESSION_ID":
            return HealthCheckIssue(
                message: "The saved session ID is invalid.",
                recovery: .startNewSession
            )

        case "METHOD_NOT_ALLOWED":
            return retry("The method sent is not permitted.")

        default:
            return retry(error.localizedDescription)
        }
    }

    private static func map(_ error: URLError) -> HealthCheckIssue? {
        switch error.code {
        case .notConnectedToInternet:
            return retry(
                "You appear to be offline. Check your internet connection and try again."
            )

        case .timedOut:
            return retry(
                "The server took too long to respond. Please try again."
            )

        case .networkConnectionLost:
            return retry(
                "The connection to the server was lost. Please try again."
            )

        case .cannotConnectToHost,
             .cannotFindHost,
             .dnsLookupFailed:
            return retry(
                "The server could not be reached. Please try again later."
            )

        case .cancelled:
            return nil

        default:
            return retry(
                "A network problem occurred. Check your connection and try again."
            )
        }
    }

    private static func retry(_ message: String) -> HealthCheckIssue {
        HealthCheckIssue(
            message: message,
            recovery: .retry
        )
    }
}
