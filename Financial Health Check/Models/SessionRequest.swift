//
//  SessionRequest.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 4. 10. 2026..
//

//  SessionRequest encoding (including the Answer enum)

import Foundation

struct SessionRequest: Encodable {
    let questionID: String
    let answer: Answer
    
    enum CodingKeys: String, CodingKey {
        case questionID = "questionId" // name needs to match exactly to the API specification in order for the server to pick it up
        case answer
    }
}

enum Answer: Encodable {
    case singleChoice(String)
    case multipleChoice([String])
    case number(Double)
    case skipped
    
    func encode(to encode: Encoder) throws {
        var container = encode.singleValueContainer() // singleValueContainer treats each input as a single json value
        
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
