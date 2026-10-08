//
//  ServerLoadingView.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 7. 10. 2026..
//

import SwiftUI

struct ServerLoadingView: View {
    let iconNamespace: Namespace.ID

    var body: some View {
        VStack(spacing: AppStyle.Layout.sectionSpacing) {
            // keep the shared circles visible during loading while the growth symbol fades away
            PulsatingIcon(
                namespace: iconNamespace,
                showsIcon: false
            )

            Text("Loading the questions...")
                .font(AppStyle.Fonts.body)
                .foregroundStyle(AppStyle.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppStyle.Colors.surface.ignoresSafeArea())
    }
}
