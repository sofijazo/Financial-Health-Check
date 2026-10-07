//
//  IntroView.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import SwiftUI

struct IntroView: View {
    let coordinationNamespace: Namespace.ID
    let onStart: () -> Void
    
    var body: some View {
        VStack {
            PulsatingIcon(
                namespace: coordinationNamespace,
                showsIcon: true
            )
            .padding(.top, 48)
            
            Text("How healthy are your financies?") // "your" is in the second row with the 'financies" which is not how the prototype looks; returnHere
                .font(AppStyle.Fonts.viewTitle)
                .foregroundStyle(AppStyle.Colors.textPrimary)
                .multilineTextAlignment(.center)
                .padding(.top, 48)
            
            Text("5 questions, 2 minutes.")
                .font(AppStyle.Fonts.body)
                .foregroundStyle(AppStyle.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.top, AppStyle.Layout.controlSpacing)

            Spacer(minLength: AppStyle.Layout.sectionSpacing)

            Button(action: onStart) {
                HStack {
                    Text("Start")

                    Image(systemName: "arrow.right")
                        .font(.system(size: 14, weight: .semibold))
                }
            }
            .buttonStyle(AppButtonStyle(kind: .primary))
            .accessibilityIdentifier("intro.startButton")
        }
        .padding(.horizontal, AppStyle.Layout.screenPadding)
        .padding(.bottom, AppStyle.Layout.bottomActionPadding)
        .background(AppStyle.Colors.surface.ignoresSafeArea())
    }
    
}

private struct IntroViewPreview: View {
    @Namespace private var iconNamespace

    var body: some View {
        IntroView(
            coordinationNamespace: iconNamespace,
            onStart: {}
        )
    }
}

#Preview {
    IntroViewPreview()
}
