//
//  ResultView.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import SwiftUI

struct ResultView: View {
    let onRestart: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Text("Your result is")
                .font(.largeTitle)

            Text("[result]")
                .font(.system(size: 64, weight: .bold))

            Button("Back to start", action: onRestart)
                .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    ResultView(onRestart: {})
}
