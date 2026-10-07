//
//  QuestionAnswerControls.swift
//  Financial Health Check
//

import SwiftUI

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
                    HStack(spacing: 12) {
                        RadioIndicator(isSelected: isSelected)
                        Text(option.title)
                        Spacer()
                    }
                }
                .buttonStyle(
                    AnswerOptionStyle(isSelected: isSelected)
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

struct MultipleChoiceAnswers: View {
    let options: [QuestionOption]
    let selections: Set<String>
    let errorMessage: String?
    let onToggle: (String) -> Void

    var body: some View {
        VStack(spacing: AppStyle.Layout.controlSpacing) {
            ForEach(options) { option in
                let isSelected = selections.contains(option.id)

                Button {
                    onToggle(option.id)
                } label: {
                    HStack(spacing: 12) {
                        Image(
                            systemName: isSelected
                                ? "checkmark.square.fill"
                                : "square"
                        )
                        .font(.system(size: 20))
                        .foregroundStyle(
                            isSelected
                                ? AppStyle.Colors.selectedBorder
                                : AppStyle.Colors.textSecondary
                        )
                        .accessibilityHidden(true)

                        Text(option.title)
                        Spacer()
                    }
                }
                .buttonStyle(
                    AnswerOptionStyle(isSelected: isSelected)
                )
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

struct NumberAnswerField: View {
    @Binding var text: String
    let errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Enter a number", text: $text)
                .keyboardType(.decimalPad)
                .textFieldStyle(
                    AppTextFieldStyle(
                        isError: errorMessage != nil
                    )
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

private struct RadioIndicator: View {
    let isSelected: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    isSelected
                        ? AppStyle.Colors.selectedBorder
                        : AppStyle.Colors.surface
                )

            Circle()
                .strokeBorder(
                    isSelected
                        ? AppStyle.Colors.selectedBorder
                        : AppStyle.Colors.border,
                    lineWidth: 2
                )

            if isSelected {
                Circle()
                    .fill(.white)
                    .frame(width: 8, height: 8)
            }
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }
}
