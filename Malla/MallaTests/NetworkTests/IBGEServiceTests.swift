//
//  IBGEServiceTests.swift
//  MallaTests
//
//  Created by Malla on 08/12/26.
//

import Foundation
import Testing
@testable import Malla

/// Unit tests verifying ``IBGEService`` HTTP requests, JSON decoding, domain mapping, error
/// handling, and per-state in-memory caching using ``MockURLProtocol``.
@Suite("IBGEService Tests")
struct IBGEServiceTests {

    /// Thread-safe invocation counter used to verify network call counts across concurrent tasks.
    private final class AtomicCounter: @unchecked Sendable {
        private let lock = NSLock()
        private var count = 0

        /// Atomically increments the counter by one and returns the updated value.
        func increment() -> Int {
            lock.withLock {
                count += 1
                return count
            }
        }

        /// Current counter value read under synchronization.
        var value: Int {
            lock.withLock { count }
        }
    }

    /// Creates a deterministic `HTTPURLResponse` for the provided URL and status code.
    private static func makeHTTPResponse(url: URL, statusCode: Int) -> HTTPURLResponse {
        HTTPURLResponse(
            url: url,
            statusCode: statusCode,
            httpVersion: nil,
            headerFields: nil
        )!
    }

    /// Verifies that a valid 200 JSON payload from the IBGE endpoint is decoded via
    /// ``IBGEMunicipalityDTO`` and mapped into ``Municipality`` domain entities.
    ///
    /// - Precondition: ``MockURLProtocol`` returns HTTP 200 with a JSON array of municipalities.
    /// - Expected result: The returned array matches the decoded `id` and `name` values and targets
    ///   the expected IBGE state endpoint URL.
    @Test("It should decode valid IBGE JSON payload and map DTOs to Municipality entities")
    func decodesValidJSONAndMapsToDomain() async throws {
        let json = """
        [
            {"id": 3550308, "nome": "São Paulo"},
            {"id": 3509502, "nome": "Campinas"}
        ]
        """
        let data = Data(json.utf8)

        let (session, sessionID) = MockURLProtocol.makeSession { request in
            let url = request.url ?? URL(string: "https://servicodados.ibge.gov.br")!
            let response = Self.makeHTTPResponse(url: url, statusCode: 200)
            return (response, data)
        }
        defer {
            session.invalidateAndCancel()
            MockURLProtocol.unregister(sessionID: sessionID)
        }

        let service = IBGEService(session: session)
        let cities = try await service.getCities(.sp)

        #expect(cities == [
            Municipality(id: 3550308, name: "São Paulo"),
            Municipality(id: 3509502, name: "Campinas")
        ])

        let recorded = MockURLProtocol.recordedRequests(for: sessionID)
        #expect(recorded.count == 1)
        #expect(
            recorded.first?.url?.absoluteString
                == "https://servicodados.ibge.gov.br/api/v1/localidades/estados/SP/municipios?orderBy=nome"
        )
    }

    /// Verifies that an empty JSON array payload returns an empty array without throwing.
    ///
    /// - Precondition: ``MockURLProtocol`` returns HTTP 200 with `[]`.
    /// - Expected result: `getCities(_:)` returns an empty `[Municipality]`.
    @Test("It should return an empty array when the API responds with an empty JSON list")
    func handlesEmptyJSONResponse() async throws {
        let (session, sessionID) = MockURLProtocol.makeSession { request in
            let url = request.url ?? URL(string: "https://servicodados.ibge.gov.br")!
            let response = Self.makeHTTPResponse(url: url, statusCode: 200)
            return (response, Data("[]".utf8))
        }
        defer {
            session.invalidateAndCancel()
            MockURLProtocol.unregister(sessionID: sessionID)
        }

        let service = IBGEService(session: session)
        let cities = try await service.getCities(.ac)

        #expect(cities.isEmpty)
    }

    /// Verifies that repeated requests for the same state hit the in-memory cache instead of
    /// issuing duplicate network requests, while a different state fetches from the network.
    ///
    /// - Precondition: First call for `.sp` succeeds and populates `IBGECityCache`.
    /// - Expected result: Second call for `.sp` performs zero additional requests; calling `.rj`
    ///   performs a new network request.
    @Test("It should cache decoded municipalities per state and avoid redundant network calls")
    func cachesCitiesPerState() async throws {
        let requestCounter = AtomicCounter()
        let (session, sessionID) = MockURLProtocol.makeSession { request in
            _ = requestCounter.increment()
            let url = request.url!
            let response = Self.makeHTTPResponse(url: url, statusCode: 200)
            let payload: String
            if url.absoluteString.contains("/estados/SP/") {
                payload = #"[{"id": 1, "nome": "Santos"}]"#
            } else {
                payload = #"[{"id": 2, "nome": "Niterói"}]"#
            }
            return (response, Data(payload.utf8))
        }
        defer {
            session.invalidateAndCancel()
            MockURLProtocol.unregister(sessionID: sessionID)
        }

        let service = IBGEService(session: session)

        let firstSP = try await service.getCities(.sp)
        let secondSP = try await service.getCities(.sp)
        let firstRJ = try await service.getCities(.rj)

        #expect(firstSP == [Municipality(id: 1, name: "Santos")])
        #expect(secondSP == firstSP)
        #expect(firstRJ == [Municipality(id: 2, name: "Niterói")])
        #expect(requestCounter.value == 2)
    }

    /// Verifies that non-2xx HTTP status codes (4xx and 5xx) throw `URLError(.badServerResponse)`
    /// and do not poison the in-memory cache.
    ///
    /// - Precondition: ``MockURLProtocol`` returns HTTP 404 or 500.
    /// - Expected result: `getCities(_:)` throws `URLError(.badServerResponse)`.
    @Test("It should throw badServerResponse on 4xx and 5xx HTTP status codes", arguments: [400, 404, 500, 503])
    func throwsOnHTTPErrorStatusCodes(statusCode: Int) async {
        let (session, sessionID) = MockURLProtocol.makeSession { request in
            let url = request.url ?? URL(string: "https://servicodados.ibge.gov.br")!
            let response = Self.makeHTTPResponse(url: url, statusCode: statusCode)
            return (response, Data())
        }
        defer {
            session.invalidateAndCancel()
            MockURLProtocol.unregister(sessionID: sessionID)
        }

        let service = IBGEService(session: session)

        await #expect {
            _ = try await service.getCities(.mg)
        } throws: { error in
            (error as? URLError)?.code == .badServerResponse
        }
    }

    /// Verifies that non-HTTP `URLResponse` objects are rejected with `URLError(.badServerResponse)`.
    ///
    /// - Precondition: ``MockURLProtocol`` returns a plain `URLResponse` instead of `HTTPURLResponse`.
    /// - Expected result: `getCities(_:)` throws `URLError(.badServerResponse)`.
    @Test("It should throw badServerResponse when response is not an HTTPURLResponse")
    func throwsOnNonHTTPResponse() async {
        let (session, sessionID) = MockURLProtocol.makeSession { request in
            let url = request.url ?? URL(string: "https://servicodados.ibge.gov.br")!
            let response = URLResponse(url: url, mimeType: "application/json", expectedContentLength: 0, textEncodingName: nil)
            return (response, Data("[]".utf8))
        }
        defer {
            session.invalidateAndCancel()
            MockURLProtocol.unregister(sessionID: sessionID)
        }

        let service = IBGEService(session: session)

        await #expect {
            _ = try await service.getCities(.ba)
        } throws: { error in
            (error as? URLError)?.code == .badServerResponse
        }
    }

    /// Verifies that network failures such as timeouts or offline errors propagate directly to the caller.
    ///
    /// - Precondition: ``MockURLProtocol`` fails with `URLError(.timedOut)` or `URLError(.notConnectedToInternet)`.
    /// - Expected result: `getCities(_:)` throws the matching `URLError`.
    @Test("It should propagate network timeout and connectivity errors", arguments: [URLError.Code.timedOut, URLError.Code.notConnectedToInternet])
    func propagatesNetworkErrors(errorCode: URLError.Code) async {
        let (session, sessionID) = MockURLProtocol.makeSession { _ in
            throw URLError(errorCode)
        }
        defer {
            session.invalidateAndCancel()
            MockURLProtocol.unregister(sessionID: sessionID)
        }

        let service = IBGEService(session: session)

        await #expect {
            _ = try await service.getCities(.pe)
        } throws: { error in
            (error as? URLError)?.code == errorCode
        }
    }

    /// Verifies that malformed JSON throws a `DecodingError` and does not cache the failed attempt,
    /// allowing a subsequent retry to succeed.
    ///
    /// - Precondition: First response returns invalid JSON; second response returns valid JSON.
    /// - Expected result: First call throws `DecodingError`; second call succeeds with mapped data.
    @Test("It should throw DecodingError on malformed JSON without caching the failure")
    func throwsDecodingErrorOnInvalidJSONAndAllowsRetry() async throws {
        let attempt = AtomicCounter()
        let (session, sessionID) = MockURLProtocol.makeSession { request in
            let call = attempt.increment()
            let url = request.url!
            let response = Self.makeHTTPResponse(url: url, statusCode: 200)
            if call == 1 {
                return (response, Data(#"{"unexpected": true}"#.utf8))
            }
            return (response, Data(#"[{"id": 42, "nome": "Curitiba"}]"#.utf8))
        }
        defer {
            session.invalidateAndCancel()
            MockURLProtocol.unregister(sessionID: sessionID)
        }

        let service = IBGEService(session: session)

        await #expect {
            _ = try await service.getCities(.pr)
        } throws: { error in
            error is DecodingError
        }

        let retryResult = try await service.getCities(.pr)
        #expect(retryResult == [Municipality(id: 42, name: "Curitiba")])
        #expect(attempt.value == 2)
    }

    /// Verifies that an HTTP 200 response with an empty 0-byte body throws `DecodingError`.
    ///
    /// - Precondition: ``MockURLProtocol`` returns HTTP 200 with empty `Data()`.
    /// - Expected result: `getCities(_:)` throws `DecodingError`.
    @Test("It should throw DecodingError when HTTP 200 returns an empty data body")
    func throwsDecodingErrorOnEmptyBody() async {
        let (session, sessionID) = MockURLProtocol.makeSession { request in
            let url = request.url ?? URL(string: "https://servicodados.ibge.gov.br")!
            let response = Self.makeHTTPResponse(url: url, statusCode: 200)
            return (response, Data())
        }
        defer {
            session.invalidateAndCancel()
            MockURLProtocol.unregister(sessionID: sessionID)
        }

        let service = IBGEService(session: session)

        await #expect {
            _ = try await service.getCities(.sc)
        } throws: { error in
            error is DecodingError
        }
    }
}
