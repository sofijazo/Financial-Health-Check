//
//  Fixtures.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 5. 10. 2026..
//

import Foundation
@testable import Financial_Health_Check

enum Fixtures {
    static let sessionID = UUID(
        uuidString: "e3b0c442-98fc-4e1e-8a1c-3b2f8f9a9d21"
    )!

    static func singleChoiceQuestion() -> Question {
        Question(
            id: "comfort",
            title: "How comfortable are you with your currect savings?",
            description: nil,
            type: .singleChoice,
            options: [
                QuestionOption(
                    id: "very",
                    title: "I feel very comfortable"
                ),
                QuestionOption(
                    id: "mid",
                    title: "I feel somewhat confortable but I want to save more"
                ),
                QuestionOption(
                    id: "little",
                    title: "I feel quite uncomfortable"
                )
            ],
            validation: QuestionValidation(
                required: true,
                min: nil,
                max: nil,
                minSelections: nil,
                maxSelections: nil
            )
        )
    }

    static func inProgressResponse(
        sessionID: UUID = sessionID,
        question: Question? = Fixtures.singleChoiceQuestion(),
        result: Result? = nil,
        current: Int = 1,
        total: Int = 5
    ) -> SessionResponse {
        SessionResponse(
            sessionID: sessionID,
            status: .inProgress,
            question: question,
            result: result,
            progress: Progress(
                current: current,
                total: total
            )
        )
    }

    static func completedResponse(
        sessionID: UUID = sessionID,
        question: Question? = nil,
        result: Result? = Result(
            score: 78,
            category: .good
        ),
        current: Int = 5,
        total: Int = 5
    ) -> SessionResponse {
        SessionResponse(
            sessionID: sessionID,
            status: .completed,
            question: question,
            result: result,
            progress: Progress(
                current: current,
                total: total
            )
        )
    }
}
