//
//  APIClient.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import Foundation

struct APIClient {
    private let baseURL = URL(string: "https://api.peakers.workers.dev")! //should this be an optional or no? returnHere
    
    func startOrResume(sessionID: UUID) async throws -> String {
        // 1. make the proper url
        let url = baseURL
            .appendingPathComponent("health-check")
            .appendingPathComponent("v1")
            .appendingPathComponent("sessions")
            .appendingPathComponent(sessionID.uuidString.lowercased())
        
        // 2. make the url request and configure it properly
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue( //this one Im a bit confused about; returnHere
            "application/json",
            forHTTPHeaderField: "Accept"
        )
        
        // 3. send the request and await the response + store it properly
        let (data, response) = try await URLSession.shared.data(for: request)
        
        // 4. enwrap the body in a guard so that an invalid response doesnt ruin everything
        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        
        let responseBody = String( //shouldnt we enwrap the data portion of the response also?; returnHere
            decoding: data,
            as: UTF8.self
        )

        print("Status code:", httpResponse.statusCode)
        print("Response:", responseBody)
        
        // 5. react to an error if there is any
        guard (200..<300).contains(httpResponse.statusCode) else { // weird way of writting the guart reverse it maybe; returnHere
            throw HTTPError(
                statusCode: httpResponse.statusCode,
                body: responseBody
            )
        }

        return responseBody
    }
}

struct HTTPError: LocalizedError {
    let statusCode: Int
    let body: String
    
    var errorDescription: String? {
        "HTTP \(statusCode): \(body)"
    }
}
