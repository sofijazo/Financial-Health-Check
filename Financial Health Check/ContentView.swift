//
//  ContentView.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var manager = HealthCheckManager()
    @State private var route: AppRoute = .intro

    var body: some View {
        Group {
            switch route {
            case .intro:
                IntroView (onStart: {
                    route = .question
                })

            case .question:
                QuestionView(onSubmit: {
                    route = .result
                })

            case .result:
                ResultView (onRestart: {
                    route = .intro
                })
            }
        }
        .animation(.easeInOut, value: route)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Item.self, inMemory: true)
}
