//
//  APIClient.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 2. 10. 2026..
//

import Foundation

struct APIClient {
    private let baseURL: URL
    private let urlSession: URLSession
    
    init(
        baseURL: URL = URL(string: "https://api.peakers.workers.dev")!,
        urlSession: URLSession = .shared
    ){
        self.baseURL = baseURL
        self.urlSession = urlSession
    }
    
    func startOrResume(sessionID: UUID) async throws -> SessionResponse {
        // 1. make the proper url (maybe have a function instead of doing it like this each time))
        let url = baseURL
            .appendingPathComponent("health-check")
            .appendingPathComponent("v1")
            .appendingPathComponent("sessions")
            .appendingPathComponent(sessionID.uuidString.lowercased())
        
        // 2. make the url request and configure it properly
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        request.timeoutInterval = 30 // so we dont query forever
        request.setValue("application/json",forHTTPHeaderField: "Accept") //tells the server that you expect a json back
        
        return try await perform(request)
    }
    
    func submit(sessionID: UUID, questionID: String, answer: Answer) async throws -> SessionResponse {
        let request = try makeSubmissionRequest(
            sessionID: sessionID,
            questionID: questionID,
            answer: answer
        )

        return try await perform(request)
    }
    
    //this is genrally private, fix this later; returnHere
    private func perform(_ request: URLRequest) async throws -> SessionResponse {
        // 3. send the request and await the response + store it properly
        let (data, response) = try await urlSession.data(for: request)
        
        // 4. enwrap the body in a guard so that an invalid response doesnt ruin everything
        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        
        let responseBody = String(decoding: data, as: UTF8.self)
        
        print("Status code:", httpResponse.statusCode)
        print("Response:", responseBody)
        
        // 5. react to an error if there is any
        guard (200..<300).contains(httpResponse.statusCode) else {
            // try? in case that the error body does not match APIErrorResponse
            let response = try? JSONDecoder().decode(APIErrorResponse.self, from: data)
            throw HTTPError(statusCode: httpResponse.statusCode, response: response, rawBody: responseBody)
        }
        
        // 6. decode the JSON body into SessionResponse
        do {
            return try JSONDecoder().decode(SessionResponse.self, from: data)
        } catch {
            print("Decode failed:", error)
            throw error
        }
    }
    
    func makeSubmissionRequest(
        sessionID: UUID,
        questionID: String,
        answer: Answer
    ) throws -> URLRequest {
        let url = baseURL
            .appendingPathComponent("health-check")
            .appendingPathComponent("v1")
            .appendingPathComponent("sessions")
            .appendingPathComponent(sessionID.uuidString.lowercased())
            .appendingPathComponent("submission")

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let submission = SessionRequest(
            questionID: questionID,
            answer: answer
        )

        request.httpBody = try JSONEncoder().encode(submission)

        return request
    }
}

// maybe you want to decode teh body into a better description latter; returnHere
struct HTTPError: Error, LocalizedError {
    let statusCode: Int
    let response: APIErrorResponse?
    let rawBody: String

    var errorDescription: String? {
        if let message = response?.message,
           !message.isEmpty {
            return message
        }
        
        //response.error is the code that api gives (eg VALIDATION_ERROR) and status code is http error code such as 404
        if let code = response?.error {
            return "\(code) (HTTP \(statusCode))"
        }
        
        if !rawBody.isEmpty {
            return "HTTP \(statusCode): \(rawBody)"
        }
        
        return "The server returned HTTP \(statusCode)."
    }
}
