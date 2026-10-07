//
//  ServerLoadingView.swift
//  Financial Health Check
//

import SwiftUI

struct ServerLoadingView: View {
    let iconNamespace: Namespace.ID

    var body: some View {
        VStack(spacing: AppStyle.Layout.sectionSpacing) {
            PulsatingIcon(
                namespace: iconNamespace,
                showsIcon: false
            )

            Text("Waiting on the server...")
                .font(AppStyle.Fonts.body)
                .foregroundStyle(AppStyle.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppStyle.Colors.surface.ignoresSafeArea())
    }
}
