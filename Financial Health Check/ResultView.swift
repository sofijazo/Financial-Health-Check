//
//  ResultView.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import SwiftUI

struct ResultView: View {
    let result: Result
    let progress: Progress
    let onRestart: () -> Void
    let onComplete: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Text("Your result")
                .font(.largeTitle)

            Text("\(result.score)")
                .font(.system(size: 64, weight: .bold))

            Text(result.category.rawValue.capitalized)
                .font(.title2)

            Button("Restart", action: onRestart)
                .buttonStyle(.borderedProminent)

            Button("Complete", action: onComplete)
                .buttonStyle(.bordered)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
