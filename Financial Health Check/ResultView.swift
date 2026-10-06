//
//  ResultView.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import SwiftUI

// bottom buttons do not align here and in the intro view, look into that
struct ResultView: View {
    let result: Result
    let progress: Progress
    let onRestart: () -> Void
    let onComplete: () -> Void
    
    @State private var animatedProgress = 0.0
    
    // transforms the 0-100 score to 0-1 score and makes sure that its never less then0 or more then 1 (min max stuff)
    private var normalizedScore: Double {
        min(max(Double(result.score) / 100, 0), 1)
    }

    var body: some View {
        VStack {
            scoreRing
                .padding(.top, AppStyle.Layout.sectionSpacing) // either use this in intro view as well or dont at all; returnHere
            
            VStack {
                Text(result.category.displayTitle)
                    .font(AppStyle.Fonts.screenTitle)
                    .foregroundStyle(AppStyle.Colors.textPrimary)
                    .multilineTextAlignment(.center)

                Text(result.category.displayDescription)
                    .font(AppStyle.Fonts.body)
                    .foregroundStyle(AppStyle.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 40)
            
            Spacer(minLength: AppStyle.Layout.sectionSpacing)
            
            VStack {
                Button("Finish", action: onComplete)
                    .buttonStyle(AppButtonStyle(kind: .primary))

                Button(action: onRestart){
                    HStack {
                        Image(systemName: "arrow.uturn.backward")
                            .font(AppStyle.Fonts.button)

                        Text("Retake")
                    }
                }
                .buttonStyle(AppButtonStyle(kind: .secondary))
            }
        }
        .padding()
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

//I dont like the way this is done redo it; returnHere
private extension ResultCategory {
    var displayTitle: String {
        switch self {
        case .poor:
            return "Just starting out"

        case .fair:
            return "Making progress"

        case .good:
            return "Solid ground"

        case .excellent:
            return "Excillent shape"
        }
    }

    var displayDescription: String {
        switch self {
        case .poor:
            return "Small steps now go a long way."

        case .fair:
            return "Good start, some gaps worth closing."

        case .good:
            return "Good habits, small gains still available"

        case .excellent:
            return "Strong savings, low debt, solid planning."
        }
    }
}

#Preview {
    ResultView(
        result: Result(
            score: 78,
            category: .good
        ),
        progress: Progress(
            current: 5,
            total: 5
        ),
        onRestart: {},
        onComplete: {}
    )
}
