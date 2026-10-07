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

        VStack {
            scoreRing
                .padding(.top, AppStyle.Layout.sectionSpacing)
            
            VStack {
                Text(presentation.title)
                    .font(AppStyle.Fonts.viewTitle)
                    .foregroundStyle(AppStyle.Colors.textPrimary)
                    .multilineTextAlignment(.center)

                Text(presentation.description)
                    .font(AppStyle.Fonts.body)
                    .foregroundStyle(AppStyle.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 40)
            
            Spacer(minLength: AppStyle.Layout.sectionSpacing)
            
            VStack(spacing: AppStyle.Layout.controlSpacing) {
                Button("Finish", action: onComplete)
                    .buttonStyle(AppButtonStyle(kind: .primary))
                    .accessibilityIdentifier("result.finishButton")

                Button(action: onRestart){
                    HStack {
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
        .padding(.top)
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
                        lineCap: .butt // .round for a rounded end
                    )
                )
                .rotationEffect(.degrees(-90)) // bc it starts from the right side normally and we need it at the top

            VStack(spacing: 4) {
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

            withAnimation(.easeOut(duration: 1.4)) {
                animatedProgress = normalizedScore
            }
        }
    }
}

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
