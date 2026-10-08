//
//  ContentView.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

//  root view and router
import SwiftUI

struct ContentView: View {
    @StateObject private var manager: HealthCheckManager
    @State private var didFinishInitialRestore = false
    @Namespace private var iconNamespace //specifies that introView and loading circle are one in the same

    init(manager: HealthCheckManager) {
        _manager = StateObject(wrappedValue: manager) // what does the "_" mean here? why are we using StateObject? why are we using WrappedValue?
    }

    // computed property determining when the loading screen should be shown = only in the transitions to and from IntroView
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
                                await manager.startOrResume() // networking -> should not hold up the main thread so we use task to do it asynchronously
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
                    .id(question.id) // this way the view will get redrawn every time we get a new question
                    
                case .completed(let result, _):
                    ResultView(
                        result: result,
                        onRestart: {
                            Task {
                                await manager.startNewSession()
                            }
                        },
                        onComplete: {
                            manager.clearSession() // why is this not enwrapped in a task too?
                        }
                    )
                }
            }
        }
        .animation(.easeInOut, value: manager.phase) // what is this for and do we really need it?
        .animation( // what is this for and do we really need it?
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
            isPresented: Binding( // explain this binding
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
            //explain this further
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
            Text(manager.issue?.message ?? "An unknown error occurred.")
        }
    }
}

#Preview {
    ContentView(manager: HealthCheckManager())
}
