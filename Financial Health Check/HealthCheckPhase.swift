//
//  HealthCheckPhase.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 7. 10. 2026..
//

enum HealthCheckPhase: Equatable {
    case idle
    case question(Question, Progress)
    case completed(Result, Progress)
}
