//
//  SessionResponse.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 3. 10. 2026..
//

//  decoding the server response so that we can actually use its values

import Foundation

struct SessionResponse: Decodable {
    let sessionID: UUID
    let status: Status
    let question: Question?
    let result: Result?
    let progress: Progress
    
    enum CodingKeys: String, CodingKey {
        case sessionID = "sessionId" // the names must fully match the API specification in order to be understood
        case status
        case question
        case result
        case progress
    }
}

//  quatable so that we can compare them with a "==" later
enum Status: String, Decodable, Equatable {
    case inProgress = "in_progress"
    case completed
}

struct Progress: Decodable, Equatable {
    let current: Int
    let total: Int
}

struct Question: Decodable, Equatable {
    let id: String
    let title: String
    let description: String?
    let type: QuestionType
    let options: [QuestionOption]?
    let validation: QuestionValidation?
}

enum QuestionType: String, Decodable, Equatable {
    case singleChoice = "single_choice"
    case multipleChoice = "multiple_choice"
    case number = "number"
}

// identifiable so that we can use foreach later
struct QuestionOption: Decodable, Equatable, Identifiable {
    let id: String
    let title: String
}

struct QuestionValidation: Decodable, Equatable {
    let required: Bool?
    let min: Double?
    let max: Double?
    let minSelections: Int?
    let maxSelections: Int?
}

struct Result: Decodable, Equatable {
    let score: Int
    let category: ResultCategory
}

enum ResultCategory: String, Decodable {
    case poor
    case fair
    case good
    case excellent
}

struct APIErrorResponse: Decodable {
    let error: String
    let field: String?
    let message: String?
}
