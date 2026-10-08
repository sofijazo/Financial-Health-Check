//
//  HealthCheckAPI.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 7. 10. 2026..
//

//  protocol that defines the networking conract
//  this is used in the HealthCheckManager as a level of abstraction above the APIClient and allows for smooth testing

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
