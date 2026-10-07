//
//  HealthCheckPhase.swift
//  Financial Health Check
//

enum HealthCheckPhase: Equatable {
    case idle
    case question(Question, Progress)
    case completed(Result, Progress)
}
