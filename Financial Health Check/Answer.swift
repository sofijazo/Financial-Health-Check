//
//  Answer.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 4. 10. 2026..
//

import Foundation

struct SessionRequest: Encodable {
    let questionID: String
    let answer: Answer
    
    enum CodingKeys: String, CodingKey {
        case questionID = "questionId"
        case answer
    }
}

enum Answer: Encodable {
    case singleChoice(String)
    case multipleChoice([String])
    case number(Double)
    case skipped
    
    func encode(to encode: Encoder) throws {
        var container = encode.singleValueContainer()
        
        switch self {
        case .singleChoice(let value):
            try container.encode(value)
        case .multipleChoice(let value):
            try container.encode(value)
        case .number(let value):
            try container.encode(value)
        case .skipped:
            try container.encodeNil()
        }
    }
}
