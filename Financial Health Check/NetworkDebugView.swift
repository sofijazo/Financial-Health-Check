//
//  NetworkDebugView.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import SwiftUI

// youre combining view and view-model responsibilities here; when you start making the actual ui make sure to separate the view part from teh model
struct NetworkDebugView: View {
    @State private var sessionID = UUID()
    @State private var responseText = "No request made yet."
    @State private var isLoading = false
    @State private var sessionResponse: SessionResponse?
    
    private let apiClient = APIClient() // instentiate the struct that actually sends the post requests

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Network test")
                .font(.title)

            Text("Session ID:")
                .font(.headline)

            Text(sessionID.uuidString)
                .font(.caption)
                .textSelection(.enabled)

            Button {
                testServer()
            } label: {
                if isLoading {
                    ProgressView()
                } else {
                    Text("Contact server")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(isLoading)
            
            if sessionResponse?.question != nil {
                Button("Submit test answer") {
                    submitTestAnswer()
                }
                .buttonStyle(.borderedProminent)
                .disabled(isLoading)
            }

            Text("Response:")
                .font(.headline)

            ScrollView {
                Text(responseText)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding()
    }

    private func testServer() {
        isLoading = true
        responseText = "Loading..."
        
        //its async thats why we use Task and we have a try catch block bc it can throw an error
        Task {
            defer {
                isLoading = false
            }
            
            do {
                let response = try await apiClient.startOrResume(
                    sessionID: sessionID
                )

                sessionResponse = response
                responseText = format(response)
            } catch {
                // there are no HTTP and URL errors here, make sure you catch those too; returnHEre
                switch error {
                case let DecodingError.keyNotFound(key, context):
                    print("Missing key:", key.stringValue)
                    print("Path:", context.codingPath.map(\.stringValue).joined(separator: "."))
                    print("Details:", context.debugDescription)
                    
                case let DecodingError.valueNotFound(type, context):
                    print("Missing value of type:", type)
                    print("Path:", context.codingPath.map(\.stringValue).joined(separator: "."))
                    print("Details:", context.debugDescription)
                    
                case let DecodingError.typeMismatch(type, context):
                    print("Wrong type:", type)
                    print("Path:", context.codingPath.map(\.stringValue).joined(separator: "."))
                    print("Details:", context.debugDescription)
                    
                case let DecodingError.dataCorrupted(context):
                    print("Invalid value")
                    print("Path:", context.codingPath.map(\.stringValue).joined(separator: "."))
                    print("Details:", context.debugDescription)
                    
                default:
                    print("Unknown decoding error:", error)
                }
                
                throw error
            }

            isLoading = false
        }
    }
    
    //formatting?; returnHere
    private func format(_ response: SessionResponse) -> String {
        switch response.status {
        case .inProgress:
            return """
            Status: In progress
            Session: \(response.sessionID)
            Progress: \(response.progress.current) of \(response.progress.total)
            Question type: \(response.question?.type.rawValue ?? "Missing")
            Question: \(response.question?.title ?? "Missing")
            """

        case .completed:
            return """
            Status: Completed
            Session: \(response.sessionID)
            Score: \(response.result?.score.description ?? "Missing")
            Category: \(response.result?.category.rawValue ?? "Missing")
            """
        }
    }
    
    private func makeTestAnswer(for question: Question) -> Answer? {
        switch question.type {
        case .singleChoice:
            guard let optionID = question.options?.first?.id else {
                return nil
            }

            return .singleChoice(optionID)

        case .multipleChoice:
            let options = question.options ?? []
            let requiredCount = max(
                question.validation?.minSelections ?? 1,
                1
            )

            let optionIDs = options
                .prefix(requiredCount)
                .map(\.id)

            guard !optionIDs.isEmpty else {
                return nil
            }

            return .multipleChoice(optionIDs)

        case .number:
            let value = question.validation?.min ?? 0
            return .number(value)
        }
    }
    
    private func submitTestAnswer() {
        guard
            let question = sessionResponse?.question,
            let answer = makeTestAnswer(for: question)
        else {
            responseText = "Cannot create a test answer."
            return
        }

        isLoading = true

        Task {
            do {
                let response = try await apiClient.submit(
                    sessionID: sessionID,
                    questionID: question.id,
                    answer: answer
                )

                sessionResponse = response
                responseText = format(response)
            } catch {
                responseText = "Submission failed:\n\(error)"
            }

            isLoading = false
        }
    }
}

#Preview {
    NetworkDebugView()
}
