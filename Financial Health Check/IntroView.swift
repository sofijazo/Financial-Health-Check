//
//  IntroView.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import SwiftUI

struct IntroView: View {
    let onStart: () -> Void
    @State private var isHaloExpanded = false
    
    var body: some View {
        VStack {
            heroIllustration
                .padding(.top, 50)
            
            Text("How healthy are your\nfinancies?")
                .font(AppStyle.Fonts.screenTitle)
                .foregroundStyle(AppStyle.Colors.textPrimary)
                .multilineTextAlignment(.center)
                .padding(.top, 48)
            
            Text("5 questions, 2 minutes")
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
            .padding(.horizontal, AppStyle.Layout.screenPadding)
        }
        .background(AppStyle.Colors.surface.ignoresSafeArea())
    }
    
    private var heroIllustration: some View {
        ZStack {
            // add animation and make it pulsate
            Circle()
                .fill(AppStyle.Colors.primarySubtle)
                .frame(
                    width: AppStyle.Layout.heroHaloSize,
                    height: AppStyle.Layout.heroHaloSize
                )
                .onAppear {
                    isHaloExpanded = true
                }
                .scaleEffect(isHaloExpanded ? 1.2 : 0.9)
                .opacity(isHaloExpanded ? 0.65 : 1)
                .animation(
                    .easeInOut(duration: 1.8)
                    .repeatForever(autoreverses: true),
                    value: isHaloExpanded
                )

            Circle()
                .fill(AppStyle.Colors.heroGradient)
                .frame(
                    width: AppStyle.Layout.heroIconSize,
                    height: AppStyle.Layout.heroIconSize
                )
//                .shadow( //shadow? returnHere
//                    color: AppStyle.Colors.primary.opacity(0.15),
//                    radius: 18,
//                    y: 10
//                )
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(AppStyle.Fonts.score)
                .foregroundStyle(.white)
                .symbolRenderingMode(.monochrome)
        }
        .frame(
            width: AppStyle.Layout.heroHaloSize,
            height: AppStyle.Layout.heroHaloSize
        )
        //.accessibilityHidden(true)
    }
}

#Preview {
    IntroView(onStart: {})
}

