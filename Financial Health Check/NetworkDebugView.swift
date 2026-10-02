//
//  NetworkDebugView.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import SwiftUI

struct NetworkDebugView: View {
    @State private var sessionID = UUID()
    @State private var responseText = "No request made yet."
    @State private var isLoading = false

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
            do {
                responseText = try await apiClient.startOrResume(
                    sessionID: sessionID
                )
            } catch {
                responseText = "Request failed:\n\(error.localizedDescription)"
            }

            isLoading = false
        }
    }
}

#Preview {
    NetworkDebugView()
}
