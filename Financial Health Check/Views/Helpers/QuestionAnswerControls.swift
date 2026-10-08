//
//  QuestionAnswerControls.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 7. 10. 2026..
//

//  view components for different answer types and also the custom radio (single choice) button

import SwiftUI

struct NumberAnswerField: View {
    @Binding var text: String
    let errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: AppStyle.Layout.inlineSpacing) {
            TextField("Enter a number", text: $text)
                // decimalPad has no minus key, so this still feels numeric while allowing negative answers
                .keyboardType(.numbersAndPunctuation)
                .textFieldStyle( // to make it look like the design
                    AppTextFieldStyle( isError: errorMessage != nil) // the custom look made
                )
                .accessibilityIdentifier("question.numberField")

            if let errorMessage {
                Text(errorMessage)
                    .font(AppStyle.Fonts.caption)
                    .foregroundStyle(AppStyle.Colors.error)
            }
        }
    }
}
struct MultipleChoiceAnswers: View {
    let options: [QuestionOption]
    let selectedOptions: Set<String>
    let errorMessage: String?
    let onToggle: (String) -> Void

    var body: some View {
        VStack(spacing: AppStyle.Layout.controlSpacing) {
            ForEach(options) { option in
                let isSelected = selectedOptions.contains(option.id)

                Button {
                    onToggle(option.id)
                } label: {
                    HStack(spacing: AppStyle.Layout.controlSpacing) {
                        Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                        .font(AppStyle.Fonts.answerIcon)
                        .foregroundStyle(isSelected ? AppStyle.Colors.selectedBorder : AppStyle.Colors.textSecondary)
                        .accessibilityHidden(true)

                        Text(option.title)
                        Spacer()
                    }
                }
                .buttonStyle(
                    AnswerOptionStyle(isSelected: isSelected) // the custom look for a button we made
                )
                // used to explain to VoiceOver what is selected (needed here bc the button selection is custom)
                .accessibilityAddTraits(
                    isSelected ? .isSelected : []
                )
                .accessibilityIdentifier(
                    "question.option.\(option.id)"
                )
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(AppStyle.Fonts.caption)
                    .foregroundStyle(AppStyle.Colors.error)
            }
        }
    }
}

struct SingleChoiceAnswers: View {
    let options: [QuestionOption]
    let selection: String?
    let onSelect: (String) -> Void

    var body: some View {
        VStack(spacing: AppStyle.Layout.controlSpacing) {
            ForEach(options) { option in
                let isSelected = selection == option.id

                Button {
                    onSelect(option.id)
                } label: {
                    HStack(spacing: AppStyle.Layout.controlSpacing) {
                        RadioIndicator(isSelected: isSelected)
                        Text(option.title)
                        Spacer()
                    }
                }
                .buttonStyle(
                    AnswerOptionStyle(isSelected: isSelected)  // the custom look for a button we made
                )
                .accessibilityAddTraits(
                    isSelected ? .isSelected : []
                )
                .accessibilityIdentifier(
                    "question.option.\(option.id)"
                )
            }
        }
    }
}

private struct RadioIndicator: View {
    let isSelected: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(isSelected ? AppStyle.Colors.selectedBorder : AppStyle.Colors.surface)

            Circle()
                .strokeBorder(
                    isSelected ? AppStyle.Colors.selectedBorder : AppStyle.Colors.border,
                    lineWidth: AppStyle.Layout.emphasizedBorderWidth
                )

            if isSelected {
                Circle()
                    .fill(AppStyle.Colors.onPrimary)
                    .frame(
                        width: AppStyle.Layout.answerIndicatorDotSize,
                        height: AppStyle.Layout.answerIndicatorDotSize
                    )
            }
        }
        .frame(
            width: AppStyle.Layout.answerIndicatorSize,
            height: AppStyle.Layout.answerIndicatorSize
        )
        .accessibilityHidden(true)
    }
}
