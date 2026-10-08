//
//  AppConfiguration.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 7. 10. 2026..
//

//  decides which dependencies should be used depandingon weather or not it is a test

import Foundation

enum AppConfiguration {
    @MainActor
    static func makeHealthCheckManager() -> HealthCheckManager {
    #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-ui-testing") { // what is processInfo and PocessInfo?
            return makeUITestManager()
        }
    #endif
        return HealthCheckManager()
    }
}

#if DEBUG
private extension AppConfiguration {
    static let uiTestDefaultsSuite = "com.szo.FinancialHealthCheck.UITests" // why this name?

    @MainActor
    static func makeUITestManager() -> HealthCheckManager {
        // do we create a user defaults suite here? what is a suite in this case?
        guard let defaults = UserDefaults(suiteName: uiTestDefaultsSuite) else {
            preconditionFailure("Could not create isolated storage for ui testing.")
        }

        // and then we clean it here, making usre its fully empty?
        defaults.removePersistentDomain(forName: uiTestDefaultsSuite)

        let scenarioName = ProcessInfo.processInfo.environment["UI_TEST_SCENARIO"] // why do we need scenario name? how is it used?
        let scenario = UITestScenario(rawValue: scenarioName ?? "") ?? .happyPath // why do we need thsi varioable?

        return HealthCheckManager(
            api: UITestHealthCheckAPI(scenario: scenario),
            defaults: defaults,
            sessionIDKey: "uiTestSessionID" // why this key?
        )
    }
}

private enum UITestScenario: String {
    case happyPath
    case optionalQuestion
    case offline
}

private actor UITestHealthCheckAPI: HealthCheckAPI {
    let scenario: UITestScenario

    init(scenario: UITestScenario) {
        self.scenario = scenario
    }

    func startOrResume(
        sessionID: UUID
    ) async throws -> SessionResponse {
        if scenario == .offline {
            throw URLError(.notConnectedToInternet)
        }

        return SessionResponse(
            sessionID: sessionID,
            status: .inProgress,
            question: question,
            result: nil,
            progress: Progress(current: 1, total: 5)
        )
    }

    func submit(
        sessionID: UUID,
        questionID: String,
        answer: Answer
    ) async throws -> SessionResponse {
        if scenario == .offline {
            throw URLError(.notConnectedToInternet)
        }

        return SessionResponse(
            sessionID: sessionID,
            status: .completed,
            question: nil,
            result: Result(score: 78, category: .good),
            progress: Progress(current: 1, total: 5)
        )
    }

    private var question: Question {
        switch scenario {
        case .happyPath:
            return Question(
                id: "income_predictability",
                title: "How predictable is your monthly income?",
                description: nil,
                type: .singleChoice,
                options: [
                    QuestionOption(
                        id: "very_predictable",
                        title: "Very predictable"
                    ),
                    QuestionOption(
                        id: "unpredictable",
                        title: "It varies significantly"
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

        case .optionalQuestion:
            return Question(
                id: "optional_accounts",
                title: "Which accounts do you use?",
                description: nil,
                type: .multipleChoice,
                options: [
                    QuestionOption(
                        id: "savings",
                        title: "Savings account"
                    ),
                    QuestionOption(
                        id: "investments",
                        title: "Investment account"
                    )
                ],
                validation: QuestionValidation(
                    required: false,
                    min: nil,
                    max: nil,
                    minSelections: 0,
                    maxSelections: 2
                )
            )

        // what is preconditionedFailure? why do we use it here and is this teh standard way of coding this?
        case .offline:
            preconditionFailure(
                "The offline scenario should fail before producing a question."
            )
        }
    }
}
#endif
