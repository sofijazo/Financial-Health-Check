//
//  PulsatingIcon.swift
//  Financial Health Check
//

import SwiftUI

struct PulsatingIcon: View {
    let namespace: Namespace.ID
    let showsIcon: Bool

    @State private var isHaloExpanded = false

    var body: some View {
        ZStack {
            ZStack {
                Circle()
                    .fill(AppStyle.Colors.primarySubtle)
                    .frame(
                        width: AppStyle.Layout.pulsatingHaloSize,
                        height: AppStyle.Layout.pulsatingHaloSize
                    )
                    .scaleEffect(isHaloExpanded ? 1.2 : 0.9)
                    .opacity(isHaloExpanded ? 0.65 : 1)

                Circle()
                    .fill(AppStyle.Colors.pulsatingIconGradient)
                    .frame(
                        width: AppStyle.Layout.pulsatingIconSize,
                        height: AppStyle.Layout.pulsatingIconSize
                    )
            }
            .matchedGeometryEffect(
                id: "pulsating-icon-circles",
                in: namespace
            )

            Image("growthIcon")
                .resizable()
                .scaledToFit()
                .frame(width: 64, height: 64)
                .matchedGeometryEffect(
                    id: "pulsating-icon-icon",
                    in: namespace
                )
                .scaleEffect(showsIcon ? 1 : 0.8)
                .opacity(showsIcon ? 1 : 0)
        }
        .frame(
            width: AppStyle.Layout.pulsatingHaloSize,
            height: AppStyle.Layout.pulsatingHaloSize
        )
        .onAppear {
            isHaloExpanded = true
        }
        .animation(
            .easeInOut(duration: 1.8)
                .repeatForever(autoreverses: true),
            value: isHaloExpanded
        )
        .accessibilityHidden(true)
    }
}
