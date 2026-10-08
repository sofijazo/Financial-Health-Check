//
//  AppConfiguration.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 7. 10. 2026..
//

//  decides which dependencies should be used depanding on weather or not it is a test

import Foundation

enum AppConfiguration {
    @MainActor
    static func makeHealthCheckManager() -> HealthCheckManager {
    #if DEBUG
        // ProcessInfo is Foundation type describing the running process.; processInfo is its shared instance; arguments contains app launch arguments, including -ui-testing
        if ProcessInfo.processInfo.arguments.contains("-ui-testing") {
            return makeUITestManager()
        }
    #endif
        return HealthCheckManager()
    }
}

#if DEBUG
private extension AppConfiguration {
    static let uiTestDefaultsSuite = "FinancialHealthCheckUITests"

    @MainActor
    static func makeUITestManager() -> HealthCheckManager {
        // we create a suite here in order to keep this data separate from the real persistent data
        guard let defaults = UserDefaults(suiteName: uiTestDefaultsSuite) else {
            preconditionFailure("Could not create isolated storage for ui testing.")
        }

        // making sure to empty it before the current test starts
        defaults.removePersistentDomain(forName: uiTestDefaultsSuite)

        // the test puts this value in the app's launch environment to choose which deterministic fake server behavior it needs
        let scenarioName = ProcessInfo.processInfo.environment["UI_TEST_SCENARIO"]
        // converting that string into an enum to prevent random names
        let scenario = UITestScenario(rawValue: scenarioName ?? "") ?? .happyPath

        return HealthCheckManager(
            api: UITestHealthCheckAPI(scenario: scenario),
            // inject the suite we just cleared; otherwise the manager would fall back to production UserDefaults and restore an old test session
            defaults: defaults,
            sessionIDKey: "uiTestSessionID"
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

    func startOrResume(sessionID: UUID) async throws -> SessionResponse {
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

    func submit(sessionID: UUID, questionID: String, answer: Answer) async throws -> SessionResponse {
        if scenario == .offline {
            throw URLError(.notConnectedToInternet)
        }

        return SessionResponse(
            sessionID: sessionID,
            status: .completed,
            question: nil,
            result: Result(score: 78, category: .good),
            progress: Progress(current: 5, total: 5)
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

        // if we reach this branch its a programming error (the offline scenario is meant to throw before a question is requested)
        case .offline:
            preconditionFailure("There has been a programming error. The offline scenario should fail before producing a question.")
        }
    }
}
#endif
