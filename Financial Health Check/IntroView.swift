//
//  IntroView.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import SwiftUI

struct IntroView: View {
    let onStart: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Text("Financial Health Check")
                .font(.largeTitle)
                .multilineTextAlignment(.center)

            Button("Start", action: onStart)
                .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    IntroView(onStart: {})
}
