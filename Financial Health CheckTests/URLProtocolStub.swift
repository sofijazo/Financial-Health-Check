//
//  URLProtocolStub.swift
//  Financial Health Check
//
//  Created by Sofija Zolotarev on 5. 10. 2026..
//

import Foundation

final class URLProtocolStub: URLProtocol {
    typealias Handler =
        (URLRequest) throws -> (HTTPURLResponse,Data)

    // URLSession creates the protocol instance itself, so the configured handler must be reachable through type-level state.
    // nonisolated(unsafe) only suppresses concurrency checking; serialized API tests and careful reset are what make this shared state safe here.
    nonisolated(unsafe) //chill bc I wont use this handler anywhere else
    static var handler: Handler? //static?; returnHere

    override class func canInit(
        with request: URLRequest
    ) -> Bool {
        true
    }

    override class func canonicalRequest(
        for request: URLRequest
    ) -> URLRequest {
        request
    }

    override func startLoading() {
        //checks whether the test configured a response
        guard let handler = Self.handler else {
            client?.urlProtocol(
                self,
                didFailWithError: URLError(.unknown)
            )
            return
        }

        do {
            let (response, data) = try handler(request)

            client?.urlProtocol(
                self,
                didReceive: response,
                cacheStoragePolicy: .notAllowed // do not put the fake response into the url cache
            )

            client?.urlProtocol(
                self,
                didLoad: data
            )

            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(
                self,
                didFailWithError: error
            )
        }
    }

    override func stopLoading() {}
}
