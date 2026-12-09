//
//  MockURLProtocol.swift
//  MallaTests
//
//  Created by Malla on 08/12/26.
//

import Foundation

/// Thread-safe `URLProtocol` stub used to intercept `URLSession` requests in unit tests without
/// performing real network calls.
///
/// Each test session registers its handler under a unique session header token so concurrent tests
/// remain completely isolated and deterministic.
final class MockURLProtocol: URLProtocol, @unchecked Sendable {

    /// Header key used to route intercepted requests to the owning test handler.
    static let sessionHeaderKey = "X-Mock-Session-ID"

    /// Closure signature that returns either an HTTP/URL response with body data or throws an error.
    typealias RequestHandler = @Sendable (URLRequest) throws -> (URLResponse, Data)

    private struct Registry {
        var handlers: [String: RequestHandler] = [:]
        var recordedRequests: [String: [URLRequest]] = [:]
    }

    private static let lock = NSLock()
    private static var registry = Registry()

    /// Creates an isolated ephemeral `URLSession` routed through ``MockURLProtocol`` and returns
    /// its unique session token for inspecting recorded requests.
    ///
    /// - Parameter handler: Synchronous response factory invoked for each intercepted request.
    /// - Returns: Tuple containing the configured `URLSession` and its registration identifier.
    static func makeSession(handler: @escaping RequestHandler) -> (session: URLSession, sessionID: String) {
        let sessionID = UUID().uuidString
        lock.withLock {
            registry.handlers[sessionID] = handler
            registry.recordedRequests[sessionID] = []
        }

        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        configuration.httpAdditionalHeaders = [sessionHeaderKey: sessionID]
        return (URLSession(configuration: configuration), sessionID)
    }

    /// Returns all `URLRequest` instances captured for the given session identifier.
    ///
    /// - Parameter sessionID: Identifier returned by ``makeSession(handler:)``.
    /// - Returns: Ordered array of requests sent through the mock session.
    static func recordedRequests(for sessionID: String) -> [URLRequest] {
        lock.withLock {
            registry.recordedRequests[sessionID] ?? []
        }
    }

    /// Removes the registered handler and recorded requests for the given session identifier.
    ///
    /// - Parameter sessionID: Identifier returned by ``makeSession(handler:)``.
    static func unregister(sessionID: String) {
        lock.withLock {
            registry.handlers.removeValue(forKey: sessionID)
            registry.recordedRequests.removeValue(forKey: sessionID)
        }
    }

    override class func canInit(with request: URLRequest) -> Bool {
        request.value(forHTTPHeaderField: sessionHeaderKey) != nil
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let sessionID = request.value(forHTTPHeaderField: Self.sessionHeaderKey) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }

        let handler: RequestHandler? = Self.lock.withLock {
            Self.registry.recordedRequests[sessionID, default: []].append(request)
            return Self.registry.handlers[sessionID]
        }

        guard let handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.cancelled))
            return
        }

        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
