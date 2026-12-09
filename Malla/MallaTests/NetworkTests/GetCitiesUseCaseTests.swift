//
//  GetCitiesUseCaseTests.swift
//  MallaTests
//
//  Created by Malla on 08/12/26.
//

import Foundation
import Testing
@testable import Malla

/// Unit tests verifying ``GetCitiesUseCase`` sorting, delegation, empty results, and error
/// propagation using a deterministic ``CityServiceProtocol`` spy.
@Suite("GetCitiesUseCase Tests")
@MainActor
struct GetCitiesUseCaseTests {

    /// Deterministic spy implementation of ``CityServiceProtocol`` for use case unit tests.
    private final class SpyCityService: CityServiceProtocol {
        var result: Result<[Municipality], any Error>
        private(set) var requestedUFs: [UFModel] = []

        init(result: Result<[Municipality], any Error> = .success([])) {
            self.result = result
        }

        func getCities(_ uf: UFModel) async throws -> [Municipality] {
            requestedUFs.append(uf)
            return try result.get()
        }
    }

    /// Verifies that ``GetCitiesUseCase`` delegates to the city service and sorts returned
    /// municipalities using `localizedStandardCompare` (case- and diacritic-aware).
    ///
    /// - Precondition: The spy service returns unsorted municipalities including accented names.
    /// - Expected result: The returned list is sorted alphabetically and the requested `UFModel`
    ///   is recorded once.
    @Test("It should fetch cities for the requested state and sort them alphabetically")
    func executesAndSortsAlphabetically() async throws {
        let unsorted = [
            Municipality(id: 1, name: "São Paulo"),
            Municipality(id: 2, name: "bauru"),
            Municipality(id: 3, name: "Campinas"),
            Municipality(id: 4, name: "Água Boa")
        ]
        let service = SpyCityService(result: .success(unsorted))
        let sut = GetCitiesUseCase(service: service)

        let sorted = try await sut.execute(uf: .sp)

        #expect(service.requestedUFs == [.sp])
        #expect(sorted.map(\.name) == ["Água Boa", "bauru", "Campinas", "São Paulo"])
    }

    /// Verifies that an empty list from the service produces an empty list from the use case.
    ///
    /// - Precondition: The spy service returns `[]`.
    /// - Expected result: `execute(uf:)` returns `[]`.
    @Test("It should return an empty array when the service returns no cities")
    func returnsEmptyArrayWhenServiceReturnsEmpty() async throws {
        let service = SpyCityService(result: .success([]))
        let sut = GetCitiesUseCase(service: service)

        let cities = try await sut.execute(uf: .rr)

        #expect(service.requestedUFs == [.rr])
        #expect(cities.isEmpty)
    }

    /// Verifies that errors thrown by ``CityServiceProtocol`` are propagated unchanged.
    ///
    /// - Precondition: The spy service throws `URLError(.timedOut)`.
    /// - Expected result: `execute(uf:)` rethrows `URLError(.timedOut)`.
    @Test("It should propagate errors thrown by the city service")
    func propagatesServiceError() async {
        let service = SpyCityService(result: .failure(URLError(.timedOut)))
        let sut = GetCitiesUseCase(service: service)

        await #expect {
            _ = try await sut.execute(uf: .ce)
        } throws: { error in
            (error as? URLError)?.code == .timedOut
        }
    }
}
