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
        VStack(spacing: AppStyle.Layout.inlineSpacing) {
            PulsatingIcon(
                namespace: coordinationNamespace,
                showsIcon: true
            )
            .padding(.top, AppStyle.Layout.heroSpacing)
            
            Text("How healthy are your finances?")
                .font(AppStyle.Fonts.viewTitle)
                .foregroundStyle(AppStyle.Colors.textPrimary)
                .multilineTextAlignment(.center)
                .padding(.top, AppStyle.Layout.heroSpacing)
            
            Text("5 questions, 2 minutes.")
                .font(AppStyle.Fonts.body)
                .foregroundStyle(AppStyle.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.top, AppStyle.Layout.controlSpacing)

            Spacer(minLength: AppStyle.Layout.sectionSpacing)

            Button(action: onStart) {
                HStack(spacing: AppStyle.Layout.inlineSpacing) {
                    Text("Start")

                    Image(systemName: "arrow.right")
                        .font(AppStyle.Fonts.buttonIcon)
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

#Preview {
    @Previewable @Namespace var iconNamespace

    IntroView(
        coordinationNamespace: iconNamespace,
        onStart: {}
    )
}
