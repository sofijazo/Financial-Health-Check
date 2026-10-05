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
            Text("How healthy are your financies?")
                .font(.largeTitle)
                .multilineTextAlignment(.center)
            
            Text("5 questions, 2 minutes")
                .font(.default)
                .multilineTextAlignment(.center)

            Button{
                onStart()
            } label: {
                Text("Start")
            }
                .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    IntroView(onStart: {})
}
