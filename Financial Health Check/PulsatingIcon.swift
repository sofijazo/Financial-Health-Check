//
//  PulsatingIcon.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 7. 10. 2026..
//

import SwiftUI

struct PulsatingIcon: View {
    let namespace: Namespace.ID
    let showsIcon: Bool

    @State private var isHaloExpanded = false

    var body: some View {
        ZStack {
            // stack two circles over each other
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
            // stress that its the same object as the loading circle
            .matchedGeometryEffect(
                id: "pulsating-icon-circles",
                in: namespace
            )
            
            // add the custom growth icon on top
            // this appears only for the introView, how do we make sure of that?
            Image("growthIcon")
                .resizable()
                .scaledToFit()
                .frame(width: 64, height: 64)
                .matchedGeometryEffect(     // why are using matchedGeometryEffect here again?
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
