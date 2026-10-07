//
//  HealthCheckAPI.swift
//  Financial Health Check
//

import Foundation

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

extension APIClient: HealthCheckAPI {}
