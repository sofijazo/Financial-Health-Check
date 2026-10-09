//
//  Financial_Health_CheckUITests.swift
//  Financial Health CheckUITests
//

import XCTest

final class Financial_Health_CheckUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testRequiredAnswerThenCompletesAndRetakesAssessment() {
        let app = launchApp(scenario: "happyPath")

        let startButton = app.buttons["intro.startButton"]
        XCTAssertTrue(startButton.waitForExistence(timeout: 3))
        startButton.tap()

        let questionTitle = app.staticTexts["question.title"]
        XCTAssertTrue(questionTitle.waitForExistence(timeout: 3))
        XCTAssertEqual(
            questionTitle.label,
            "How predictable is your monthly income?"
        )

        let submitButton = app.buttons["question.submitButton"]
        submitButton.tap()

        let requiredAlert = app.alerts["Answer required"]
        XCTAssertTrue(requiredAlert.waitForExistence(timeout: 2))
        XCTAssertTrue(
            requiredAlert.staticTexts[
                "This question is required. Select an answer to continue."
            ].exists
        )
        requiredAlert.buttons["OK"].tap()

        let answer = app.buttons[
            "question.option.very_predictable"
        ]
        XCTAssertTrue(answer.waitForExistence(timeout: 2))
        answer.tap()
        submitButton.tap()

        let score = app.staticTexts["result.score"]
        XCTAssertTrue(score.waitForExistence(timeout: 3))
        XCTAssertEqual(score.label, "78")
        XCTAssertTrue(app.staticTexts["Solid ground"].exists)

        app.buttons["result.retakeButton"].tap()
        XCTAssertTrue(questionTitle.waitForExistence(timeout: 3))
    }

    @MainActor
    func testOptionalQuestionChangesBetweenSkipAndSubmit() async {
        let app = launchApp(scenario: "optionalQuestion")

        let startButton = app.buttons["intro.startButton"]
        XCTAssertTrue(startButton.waitForExistence(timeout: 3))
        startButton.tap()

        let actionButton = app.buttons["question.submitButton"]
        XCTAssertTrue(actionButton.waitForExistence(timeout: 3))
        await waitForLabel("Skip", on: actionButton)

        let option = app.buttons["question.option.savings"]
        XCTAssertTrue(option.waitForExistence(timeout: 2))

        option.tap()
        await waitForLabel("Submit", on: actionButton)

        option.tap()
        await waitForLabel("Skip", on: actionButton)

        actionButton.tap()

        XCTAssertTrue(
            app.staticTexts["result.score"].waitForExistence(timeout: 3)
        )
    }

    @MainActor
    private func waitForLabel(
        _ expectedLabel: String,
        on element: XCUIElement,
        timeout: TimeInterval = 2
    ) async {
        let predicate = NSPredicate(
            format: "label == %@",
            expectedLabel
        )

        let expectation = XCTNSPredicateExpectation(
            predicate: predicate,
            object: element
        )

        await fulfillment(
            of: [expectation],
            timeout: timeout
        )
    }

    @MainActor
    func testOfflineErrorOffersRecoveryActions() {
        let app = launchApp(scenario: "offline")

        let startButton = app.buttons["intro.startButton"]
        XCTAssertTrue(startButton.waitForExistence(timeout: 3))
        startButton.tap()

        let errorAlert = app.alerts["Something went wrong"]
        XCTAssertTrue(errorAlert.waitForExistence(timeout: 3))
        XCTAssertTrue(
            errorAlert.staticTexts[
                "You appear to be offline. Check your internet connection and try again."
            ].exists
        )
        XCTAssertTrue(errorAlert.buttons["Reload"].exists)
        XCTAssertTrue(errorAlert.buttons["Dismiss"].exists)

        errorAlert.buttons["Dismiss"].tap()
        XCTAssertTrue(startButton.waitForExistence(timeout: 2))
    }

    @MainActor
    private func launchApp(scenario: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launchEnvironment["UI_TEST_SCENARIO"] = scenario
        app.launch()
        return app
    }
}
