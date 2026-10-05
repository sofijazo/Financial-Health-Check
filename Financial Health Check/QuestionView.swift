//
//  QuestionView.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import SwiftUI
import Foundation

struct QuestionView: View {
    @State private var selectedOptionID: String?
    @State private var selectedOptionIDs: Set<String> = []
    @State private var numberText = ""

    let question: Question
    let progress: Progress
    let isLoading: Bool
    let onSubmit: (Answer) -> Void
    
    private var numberValue: Double? {
        Double(numberText)
    }
    
    private var preparedAnswer: Answer? {
        switch question.type {
        case .singleChoice:
            guard let selectedOptionID else {
                return nil
            }
            
            return .singleChoice(selectedOptionID)
            
        case .multipleChoice:
            let minimum = question.validation?.minSelections
            ?? (question.validation?.required == true ? 1 : 0)
            
            let maximum = question.validation?.maxSelections
            ?? question.options?.count
            ?? 0
            
            guard selectedOptionIDs.count >= minimum,
                  selectedOptionIDs.count <= maximum else {
                return nil
            }
            
            // does the server accept the answers in whatever order? probably but do check and add code accordingly; returnHere
            
            return .multipleChoice(Array(selectedOptionIDs))
            
        case .number:
            guard let numberValue else {
                return nil
            }
            
            if let minimum = question.validation?.min,
               numberValue < minimum {
                return nil
            }
            
            if let maximum = question.validation?.max,
               numberValue > maximum {
                return nil
            }
            
            return .number(numberValue)
        }
    }

    var body: some View {
        VStack(spacing: 24) {
            Text("Question \(progress.current) of \(progress.total)")
                .font(.subheadline)

            Text(question.title)
                .font(.title2)
                .multilineTextAlignment(.center)

            if let description = question.description {
                Text(description)
                    .multilineTextAlignment(.center)
            }

            switch question.type {
            case .singleChoice:
                ForEach(question.options ?? []) { option in
                    Button {
                        selectedOptionID = option.id
                    } label: {
                        HStack {
                            Image(
                                systemName: selectedOptionID == option.id
                                ? "circle.inset.filled"
                                : "circle"
                            )
                            
                            Text(option.title)
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)
                }
                
            case .multipleChoice:
                ForEach(question.options ?? []) { option in
                    Button {
                        if selectedOptionIDs.contains(option.id) {
                            selectedOptionIDs.remove(option.id)
                        } else {
                            let maximum = question.validation?.maxSelections
                            
                            if let maximum {
                                if selectedOptionIDs.count < maximum {
                                    selectedOptionIDs.insert(option.id)
                                }
                            } else {
                                selectedOptionIDs.insert(option.id)
                            }
                        }
                    } label: {
                        HStack {
                            Image(
                                systemName: selectedOptionIDs.contains(option.id)
                                ? "checkmark.square.fill"
                                : "square"
                            )
                            
                            Text(option.title)
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)
                }
                
            case .number:
                TextField("Enter a number", text: $numberText)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                
                if let minimum = question.validation?.min,
                   let maximum = question.validation?.max {
                    Text("Enter a value from \(minimum.formatted()) to \(maximum.formatted()).")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            Button {
                guard let answer = preparedAnswer else {
                    return
                }

                onSubmit(answer)
            } label: {
                if isLoading {
                    ProgressView()
                } else {
                    Text("Submit")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(preparedAnswer == nil || isLoading)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
