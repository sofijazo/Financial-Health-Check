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
    @State private var didFinishInitialRestore = false

    var body: some View {
        Group {
            if !didFinishInitialRestore || (manager.isLoading && manager.phase == .idle) {
                ProgressView("Loading session…")
            } else {
                
                switch manager.phase {
                case .idle:
                    IntroView {
                        Task {
                            await manager.startOrResume()
                        }
                    }
                    
                case .question(let question, let progress):
                    QuestionView(
                        question: question,
                        progress: progress,
                        isLoading: manager.isLoading,
                        onSubmit: { answer in
                            Task {
                                await manager.submit(answer)
                            }
                        }
                    )
                    .id(question.id) //local answer state resets when the server sends the next question
                    
                case .completed(let result, let progress):
                    ResultView(
                        result: result,
                        progress: progress,
                        onRestart: {
                            Task {
                                await manager.startNewSession()
                            }
                        },
                        onComplete: {
                            manager.clearSession()
                        }
                    )
                }
            }
        }
        .animation(.easeInOut, value: manager.phase)
        .onAppear{
            Task {
                guard !didFinishInitialRestore else {
                    return
                }

                await manager.restoreIfNeeded()
                didFinishInitialRestore = true
            }
        }
        .alert(
            "Something went wrong",
            isPresented: Binding(
                get: {
                    manager.errorMessage != nil
                },
                set: { isPresented in
                    if !isPresented {
                        manager.dismissError()
                    }
                }
            )
        ) {
            if manager.shouldOfferNewSessionRecovery {
                Button("Start New Session") {
                    manager.dismissError()

                    Task {
                        await manager.startNewSession()
                    }
                }
            } else {
                Button("Retry") {
                    manager.dismissError()

                    Task {
                        switch manager.phase {
                        case .idle:
                            await manager.startOrResume()

                        case .question(_, _), .completed(_, _):
                            await manager.reconcileSession()
                        }
                    }
                }
            }

            Button("Dismiss", role: .cancel) {
                manager.dismissError()
            }
        } message: {
            Text(manager.errorMessage ?? "An unknown error occurred.")
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Item.self, inMemory: true)
}
