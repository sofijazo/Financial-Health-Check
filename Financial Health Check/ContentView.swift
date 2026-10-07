//
//  ContentView.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import SwiftUI

struct ContentView: View {
    @StateObject private var manager: HealthCheckManager
    @State private var didFinishInitialRestore = false
    @Namespace private var iconNamespace

    init(manager: HealthCheckManager) {
        _manager = StateObject(wrappedValue: manager)
    }

    private var isShowingServerLoading: Bool {
        !didFinishInitialRestore || (manager.isLoading && manager.phase == .idle)
    }

    var body: some View {
        ZStack {
            if isShowingServerLoading {
                ServerLoadingView(
                    iconNamespace: iconNamespace
                )
            } else {
                
                switch manager.phase {
                case .idle:
                    IntroView(
                        coordinationNamespace: iconNamespace,
                        onStart: {
                            Task {
                                await manager.startOrResume()
                            }
                        }
                    )
                    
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
                    .id(question.id)
                    
                case .completed(let result, _):
                    ResultView(
                        result: result,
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
        .animation(
            .spring(response: 0.65, dampingFraction: 0.85),
            value: isShowingServerLoading
        )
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
                    manager.issue != nil
                },
                set: { isPresented in
                    if !isPresented {
                        manager.dismissError()
                    }
                }
            )
        ) {
            if manager.issue?.recovery == .startNewSession {
                Button("Start New Session") {
                    manager.dismissError()

                    Task {
                        await manager.startNewSession()
                    }
                }
            } else {
                Button("Reload") {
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
            Text(
                manager.issue?.message
                    ?? "An unknown error occurred."
            )
        }
    }

}

#Preview {
    ContentView(manager: HealthCheckManager())
}
