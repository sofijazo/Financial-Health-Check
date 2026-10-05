//
//  QuestionView.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import SwiftUI

struct QuestionView: View {
    let onSubmit: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Text("[Questions]")
                .font(.title2)
                .multilineTextAlignment(.center)

            Button("Submit", action: onSubmit)
                .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
}

#Preview {
    QuestionView(onSubmit: {})
}
