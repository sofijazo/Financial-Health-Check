//
//  ResultView.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import SwiftUI

struct ResultView: View {
    let result: Result
    let onRestart: () -> Void
    let onComplete: () -> Void
    
    @State private var animatedProgress = 0.0
    
    // transforms the 0-100 score to 0-1 score and makes sure that its never less then 0 or more then 1 (min max stuff)
    private var normalizedScore: Double {
        min(max(Double(result.score) / 100, 0), 1)
    }

    var body: some View {
        let presentation = result.category.presentation

        VStack(spacing: AppStyle.Layout.inlineSpacing) {
            scoreRing
                .padding(.top, AppStyle.Layout.sectionSpacing)
            
            VStack(spacing: AppStyle.Layout.inlineSpacing) {
                Text(presentation.title) // main feedback (e.g. good, fair, poor, excillent)
                    .font(AppStyle.Fonts.viewTitle)
                    .foregroundStyle(AppStyle.Colors.textPrimary)
                    .multilineTextAlignment(.center)

                Text(presentation.description) // longer feedback (e.g. "Good habits, small gains still available")
                    .font(AppStyle.Fonts.body)
                    .foregroundStyle(AppStyle.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, AppStyle.Layout.resultFeedbackSpacing)
            
            Spacer(minLength: AppStyle.Layout.sectionSpacing)
            
            VStack(spacing: AppStyle.Layout.controlSpacing) {
                // takes you to the introView
                Button("Finish", action: onComplete)
                    .buttonStyle(AppButtonStyle(kind: .primary))
                    .accessibilityIdentifier("result.finishButton")

                // takes you to the QuestionView to take another quiz
                Button(action: onRestart){
                    HStack(spacing: AppStyle.Layout.inlineSpacing) {
                        Image(systemName: "arrow.uturn.backward")
                            .font(AppStyle.Fonts.button)

                        Text("Retake")
                    }
                }
                .buttonStyle(AppButtonStyle(kind: .secondary))
                .accessibilityIdentifier("result.retakeButton")
            }
        }
        .padding(.horizontal, AppStyle.Layout.screenPadding)
        .padding(.top, AppStyle.Layout.standardPadding)
        .padding(.bottom, AppStyle.Layout.bottomActionPadding)
        .background(AppStyle.Colors.surface.ignoresSafeArea())
    }
    
    private var scoreRing: some View {
        ZStack {
            Circle()
                .stroke(
                    AppStyle.Colors.primarySubtle,
                    lineWidth: AppStyle.Layout.scoreRingWidth
                )

            Circle()
                .trim(from: 0, to: animatedProgress)
                .stroke(
                    AppStyle.Colors.primary,
                    style: StrokeStyle(
                        lineWidth: AppStyle.Layout.scoreRingWidth,
                        lineCap: .butt // .butt means flat ending (use .round for a rounded end)
                    )
                )
                .rotationEffect(AppStyle.Motion.scoreRingStartAngle) // this is because it starts from the right side normally and we need it to start at the top

            VStack(spacing: AppStyle.Layout.compactSpacing) {
                Text("\(result.score)")
                    .font(AppStyle.Fonts.score)
                    .foregroundStyle(AppStyle.Colors.textPrimary)
                    .accessibilityIdentifier("result.score")

                Text("/100")
                    .font(AppStyle.Fonts.body)
                    .foregroundStyle(AppStyle.Colors.textSecondary)
            }
        }
        .frame(
            width: AppStyle.Layout.scoreRingSize,
            height: AppStyle.Layout.scoreRingSize
        )
        .onAppear {
            animatedProgress = 0

            // finish the progress animation softly within 1.4s
            withAnimation(.easeOut(duration: AppStyle.Motion.scoreRingDuration)) {
                animatedProgress = normalizedScore
            }
        }
    }
}

// added a presentation variable to ResultCategory so that we can access title and description quicker and cleaner
private extension ResultCategory {
    var presentation: (title: String, description: String) {
        switch self {
        case .poor:
            return (
                "Just starting out",
                "Small steps now go a long way."
            )

        case .fair:
            return (
                "Making progress",
                "Good start, some gaps worth closing."
            )

        case .good:
            return (
                "Solid ground",
                "Good habits, small gains still available"
            )

        case .excellent:
            return (
                "Excellent shape",
                "Strong savings, low debt, solid planning."
            )
        }
    }
}

#Preview {
    ResultView(
        result: Result(
            score: 78,
            category: .good
        ),
        onRestart: {},
        onComplete: {}
    )
}
