//
//  HealthCheckPhase.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 7. 10. 2026..
//

// mutually exclusive phase enum prevents impossible combinations (e.g. showing a question and a result at the same time)
enum HealthCheckPhase: Equatable {
    case idle
    case question(Question, Progress)
    case completed(Result, Progress)
}
