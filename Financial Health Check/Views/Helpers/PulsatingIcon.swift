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
                    .scaleEffect(
                        isHaloExpanded ? AppStyle.Motion.haloExpandedScale : AppStyle.Motion.haloContractedScale
                    )
                    .opacity(isHaloExpanded ? AppStyle.Opacity.expandedHalo : 1)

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
            
            Image("growthIcon")
                .resizable()
                .scaledToFit()
                .frame(
                    width: AppStyle.Layout.growthIconSize,
                    height: AppStyle.Layout.growthIconSize
                )
                .matchedGeometryEffect( // for the icon inside the circle so that it doesnt disappear ubruptly
                    id: "pulsating-icon-icon",
                    in: namespace
                )
                .scaleEffect(showsIcon ? 1 : AppStyle.Motion.hiddenIconScale)
                .opacity(showsIcon ? 1 : 0) //  we should show the icon depending on weather or not we are in introView
        }
        .frame(
            width: AppStyle.Layout.pulsatingHaloSize,
            height: AppStyle.Layout.pulsatingHaloSize
        )
        .onAppear {
            isHaloExpanded = true
        }
        .animation(
            .easeInOut(duration: AppStyle.Motion.haloDuration)
                .repeatForever(autoreverses: true),
            value: isHaloExpanded
        )
        .accessibilityHidden(true)
    }
}
