//
//  APIClient.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

//  prepares requests and communicates with the server

import Foundation

struct APIClient: HealthCheckAPI {
    private let baseURL: URL
    private let urlSession: URLSession
    
    init(
        baseURL: URL = URL(string: "https://api.peakers.workers.dev")!, // the peaks-provided url for contacting the server
        urlSession: URLSession = .shared
    ){
        self.baseURL = baseURL
        self.urlSession = urlSession
    }
    
    func startOrResume(sessionID: UUID) async throws -> SessionResponse {
        // make the url via a custom function
        let url = makeURL(for: "contact", sessionID: sessionID)
        
        // make the url request and configure it properly
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30 // so we dont query forever
        request.setValue("application/json",forHTTPHeaderField: "Accept") //tells the server that you expect a json back
        
        return try await perform(request) // perform is gonna communicate with the server so we cant have the main thread stall -> use await
    }
    
    // submit an answer request to the server; making the request and performing it is separate for testing purposes
    func submit(sessionID: UUID, questionID: String, answer: Answer) async throws -> SessionResponse {
        let request = try makeSubmissionRequest(sessionID: sessionID, questionID: questionID, answer: answer)

        return try await perform(request)
    }
    
    // both endpoints use the same status-code and decoding path so they fail in the same way
    private func perform(_ request: URLRequest) async throws -> SessionResponse {
        // send the request and await the response + store it properly
        let (data, response) = try await urlSession.data(for: request)
        
        // enwrap the response body in a guard because we cant continue unless we have a valid response
        guard let httpResponse = response as? HTTPURLResponse else { //as? in case it is not an http response
            throw URLError(.badServerResponse)
        }
            
        // react to an error if there is any
        guard (200..<300).contains(httpResponse.statusCode) else {
            // try? because the error body might not match the APIErrorResponse format
            let response = try? JSONDecoder().decode(APIErrorResponse.self, from: data)
            throw HTTPError(statusCode: httpResponse.statusCode, response: response)
        }
        
        return try JSONDecoder().decode(
            SessionResponse.self,
            from: data
        )
    }
    
    func makeSubmissionRequest(sessionID: UUID, questionID: String, answer: Answer) throws -> URLRequest {
        // make the url
        let url = makeURL(for: "submission", sessionID: sessionID)

        // make the request and configure it properly
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Accept") // we accept a json back
        request.setValue("application/json", forHTTPHeaderField: "Content-Type") // this time we actually have a body to send and thats why we need to specify that it is a json

        // wrap it all up in the SessionRequest format
        let submission = SessionRequest(questionID: questionID, answer: answer)

        // encode it for the server
        request.httpBody = try JSONEncoder().encode(submission)

        return request
    }
    
    // custom function that makes the appropriate url for different requests
    func makeURL(for urlPurpose: String, sessionID: UUID) -> URL {
        var url = baseURL
            .appendingPathComponent("health-check")
            .appendingPathComponent("v1")
            .appendingPathComponent("sessions")
            .appendingPathComponent(sessionID.uuidString.lowercased())
        
        if urlPurpose == "submission" {
            url = url.appendingPathComponent("submission")
        }
        
        return url
    }
}

struct HTTPError: Error, LocalizedError {
    let statusCode: Int
    let response: APIErrorResponse?

    // computed property discribing the error (used through error.localizedDescription in HealthCheckErrorMapper because LocalizedError exposes this value to Foundation)
    var errorDescription: String? {
        // if the error contains a user-readable message, then use that
        if let message = response?.message, !message.isEmpty {
            return message
        }
        
        // if not, use the next best thing
        //response.error is the code that api gives (eg VALIDATION_ERROR) and status code is http error code such as 404
        if let code = response?.error {
            return "\(code) (HTTP \(statusCode))"
        }
        
        return "The server returned HTTP \(statusCode)."
    }
}
