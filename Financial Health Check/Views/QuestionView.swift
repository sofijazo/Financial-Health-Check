//
//  QuestionView.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import SwiftUI

// give an alert when the user tries to press a disabled submit button
private enum QuestionSubmissionAlert: Identifiable {
    // its disabled either because the user is entering an invalid input or none at all
    case required(String)
    case invalidNumber(String)

    var id: String {
        switch self {
        case .required: return "required"
        case .invalidNumber: return "invalidNumber"
        }
    }

    var title: String {
        switch self {
        case .required: return "Answer required"
        case .invalidNumber:return "Numerical answer required"
        }
    }

    var message: String {
        switch self {
        case .required(let message), .invalidNumber(let message):
            return message
        }
    }
}

struct QuestionView: View {
    @State private var draft = QuestionAnswerDraft()
    @State private var didAttemptSubmission = false
    @State private var didExceedMultipleChoiceMaximum = false
    @State private var submissionAlert: QuestionSubmissionAlert?

    let question: Question
    let progress: Progress
    let isLoading: Bool
    let onSubmit: (Answer) -> Void

    private var evaluation: QuestionAnswerEvaluation {
        QuestionAnswerEvaluator.evaluate(draft, for: question)
    }

    private var requiredAlertMessage: String {
        switch question.type {
        case .singleChoice, .multipleChoice:
            return "This question is required. Select an answer to continue."

        case .number:
            return "This question is required. Enter a numerical answer to continue."
        }
    }

    private var numberErrorMessage: String? {
        guard question.type == .number else {
            return nil
        }

        return evaluation.invalidMessage
    }

    private var multipleChoiceErrorMessage: String? {
        if didExceedMultipleChoiceMaximum {
            return selectionMessage(prefix: "Select no more than", count: question.maximumSelectionCount)
        }

        if didAttemptSubmission, draft.multipleChoiceIDs.count < question.minimumSelectionCount {
            return selectionMessage(prefix: "Select at least", count: question.minimumSelectionCount)
        }

        return nil
    }

    private var isSubmitVisuallyInactive: Bool {
        // it looks disabled, but remains tappable so submitAnswer can explain what needs fixing
        let isMissingRequiredAnswer = question.isRequired && !evaluation.hasInput
        let hasInvalidNumber = question.type == .number && evaluation.invalidMessage != nil

        return isMissingRequiredAnswer || hasInvalidNumber
    }

    private var submitButtonTitle: String {
        if isLoading {
            return evaluation.hasInput ? "Submitting…" : "Skipping…"
        }

        if !question.isRequired && !evaluation.hasInput {
            return "Skip"
        }

        return "Submit"
    }

    private var submitAccessibilityHint: String {
        if question.isRequired && !evaluation.hasInput {
            return requiredAlertMessage
        }

        return evaluation.invalidMessage ?? ""
    }

    var body: some View {
        VStack(spacing: .zero) {
            questionProgress

            ScrollView {
                VStack(alignment: .leading, spacing: .zero) {
                    Text(question.title)
                        .font(AppStyle.Fonts.questionTitle)
                        .foregroundStyle(AppStyle.Colors.textPrimary)
                        .multilineTextAlignment(.leading)
                        .padding(.top, AppStyle.Layout.sectionSpacing)
                        .accessibilityIdentifier("question.title")

                    if let description = question.description {
                        Text(description)
                            .font(AppStyle.Fonts.body)
                            .foregroundStyle(AppStyle.Colors.textSecondary)
                            .multilineTextAlignment(.leading)
                            .padding(.top, AppStyle.Layout.controlSpacing)
                    }

                    answerControls
                        .padding(.top, AppStyle.Layout.sectionSpacing)
                        // freeze the submitted draft until the server accepts it or returns an error
                        .disabled(isLoading)
                }
            }

            submitButton
                .padding(.top, AppStyle.Layout.controlSpacing)
        }
        .padding(.horizontal, AppStyle.Layout.screenPadding)
        .padding(.top, AppStyle.Layout.screenPadding)
        .padding(.bottom, AppStyle.Layout.bottomActionPadding)
        .background(AppStyle.Colors.surface.ignoresSafeArea())
        .alert(item: $submissionAlert) { alert in
            Alert(
                title: Text(alert.title),
                message: Text(alert.message),
                dismissButton: .cancel(Text("OK"))
            )
        }
    }

    private var questionProgress: some View {
        VStack(alignment: .leading, spacing: AppStyle.Layout.inlineSpacing) {
            Text("Question \(progress.current) of \(progress.total)")
            .font(AppStyle.Fonts.caption)
            .foregroundStyle(AppStyle.Colors.textSecondary)

            ProgressView(
                value: Double(progress.current),
                total: Double(progress.total)
            )
            .progressViewStyle(.linear)
            .tint(AppStyle.Colors.primary)
            .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private var answerControls: some View {
        switch question.type {
        case .singleChoice:
            SingleChoiceAnswers(
                options: question.options ?? [],
                selection: draft.singleChoiceID,
                onSelect: { optionID in
                    draft.singleChoiceID = optionID
                }
            )

        case .multipleChoice:
            MultipleChoiceAnswers(
                options: question.options ?? [],
                selectedOptions: draft.multipleChoiceIDs,
                errorMessage: multipleChoiceErrorMessage,
                onToggle: toggleMultipleChoice
            )

        case .number:
            NumberAnswerField(
                text: $draft.numberText,
                errorMessage: numberErrorMessage
            )
        }
    }

    private var submitButton: some View {
        Button(action: submitAnswer) {
            HStack(spacing: AppStyle.Layout.inlineSpacing) {
                if isLoading {
                    ProgressView()
                        .tint(AppStyle.Colors.onPrimary)
                }

                Text(submitButtonTitle)

                if !isLoading {
                    Image(systemName: "arrow.right")
                        .font(AppStyle.Fonts.buttonIcon)
                }
            }
        }
        .buttonStyle(AppButtonStyle(kind: .primary))
        .opacity(isSubmitVisuallyInactive ? AppStyle.Opacity.disabled : 1)
        .disabled(isLoading)
        .accessibilityLabel(submitButtonTitle)
        .accessibilityHint(submitAccessibilityHint)
        .accessibilityIdentifier("question.submitButton")
    }

    private func submitAnswer() {
        switch evaluation.status {
        case .valid(let answer):
            onSubmit(answer)

        case .empty where !question.isRequired:
            onSubmit(.skipped)

        case .empty:
            didAttemptSubmission = true
            submissionAlert = .required(requiredAlertMessage)

        case .invalid(let message):
            didAttemptSubmission = true

            if question.type == .number {
                submissionAlert = .invalidNumber(message)
            }
        }
    }

    private func toggleMultipleChoice(_ optionID: String) {
        let didToggle = draft.toggleMultipleChoice(optionID, maximum: question.maximumSelectionCount)

        // an extra option is not selected; this flag only reveals the reason beside the choices
        didExceedMultipleChoiceMaximum = !didToggle
    }

    private func selectionMessage(prefix: String, count: Int) -> String {
        let noun = count == 1 ? "option" : "options"
        return "\(prefix) \(count) \(noun)."
    }
}

#Preview("Number question") {
    QuestionView(
        question: Question(
            id: "emergency_fund",
            title: "How many months of expenses can your emergency fund cover?",
            description: "Think about money you can access quickly.",
            type: .number,
            options: nil,
            validation: QuestionValidation(
                required: true,
                min: 0,
                max: 36,
                minSelections: nil,
                maxSelections: nil
            )
        ),
        progress: Progress(current: 2, total: 5),
        isLoading: false,
        onSubmit: { answer in
            print(answer)
        }
    )
}
