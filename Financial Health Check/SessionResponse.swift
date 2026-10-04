//
//  SessionResponse.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 3. 10. 2026..
//

import Foundation

// decodable -> type can be decoded from JSON;
// equatable -> tupe can be compared with another instance of the same type (so perhaps unncessary here)
// identifiable -> supplies a stable identity via the id property and allows us to use ForEach on it
// status, result and progress are a bit ambiguous -> look into changing them; returnHere
struct SessionResponse: Decodable, Equatable {
    let sessionID: UUID
    let status: Status
    let question: Question?
    let result: Result?
    let progress: Progress
    
    // we need the coding keys bc sessionID is not the exact same name as what api says so we gotta translate it to sessionId
    enum CodingKeys: String, CodingKey {
        case sessionID = "sessionId"
        case status
        case question
        case result
        case progress
    }
}

enum Status: String, Decodable, Equatable {
    case inProgress = "in_progress"
    case completed
}

struct Progress: Decodable, Equatable {
    let current: Int
    let total: Int
}

struct Question: Decodable, Equatable, Identifiable {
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

enum ResultCategory: String, Decodable, Equatable {
    case poor
    case fair
    case good
    case excellent
}

struct APIErrorResponse: Decodable, Equatable {
    let error: String
    let field: String?
    let message: String?
}
