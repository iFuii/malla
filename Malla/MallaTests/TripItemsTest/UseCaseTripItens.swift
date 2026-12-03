//
//  UseCaseTripItens.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 03/12/26.
//

import Foundation
import Testing
@testable import Malla

struct UseCaseTripItens {
    
    @Test()
    func emptyName() async {
        let repository = await MockTripItemsRepository()
            let sut = CreateItemUseCase(repository: repository, idLuggage: UUID())

            let request = CreateItemRequest(
                id: UUID(),
                name: "",
                quantity: 2,
                size: 2,
                isEssencial: false,
                trip: TripModel(id: UUID(), name: "Trip", date: Date(), photo: Data(),
                type: .freeTime, itens: [], duration: 10,
                ufOrigin: .ac, ufDestination: .al,
                origin: "o", destination: "d"),
                luggage: TripLuggageModel(id: UUID(), name: "Mala", litersTotal: .s)
            )

            await #expect(throws: ItemsUseCaseError.emptyName) {
                try await sut.execute(request)
            }
            #expect(repository.createdItems.isEmpty)
        }
    @Test
    func whitespaceName() async {
        let repository = await MockTripItemsRepository()
        let sut = CreateItemUseCase(repository: repository, idLuggage: UUID())

        let request = CreateItemRequest(
            id: UUID(),
            name: " \n\t ",
            quantity: 2,
            size: 2,
            isEssencial: false,
            trip: TripModel(id: UUID(), name: "Trip", date: Date(), photo: Data(),
            type: .freeTime, itens: [], duration: 10,
            ufOrigin: .ac, ufDestination: .al,
            origin: "o", destination: "d"),
            luggage: TripLuggageModel(id: UUID(), name: "Mala", litersTotal: .s)
        )

        await #expect(throws: ItemsUseCaseError.emptyName) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
    }

    @Test
    func zeroQuantity() async {
        let repository = await MockTripItemsRepository()
        let sut = CreateItemUseCase(repository: repository, idLuggage: UUID())

        let request = CreateItemRequest(
            id: UUID(),
            name: "Camiseta",
            quantity: 0,
            size: 2,
            isEssencial: false,
            trip: TripModel(id: UUID(), name: "Trip", date: Date(), photo: Data(),
            type: .freeTime, itens: [], duration: 10,
            ufOrigin: .ac, ufDestination: .al,
            origin: "o", destination: "d"),
            luggage: TripLuggageModel(id: UUID(), name: "Mala", litersTotal: .s)
        )

        await #expect(throws: ItemsUseCaseError.invalidQuantity) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
    }

    @Test
    func negativeQuantity() async {
        let repository = await MockTripItemsRepository()
        let sut = CreateItemUseCase(repository: repository, idLuggage: UUID())

        let request = CreateItemRequest(
            id: UUID(),
            name: "Camiseta",
            quantity: -1,
            size: 2,
            isEssencial: false,
            trip: TripModel(id: UUID(), name: "Trip", date: Date(), photo: Data(),
            type: .freeTime, itens: [], duration: 10,
            ufOrigin: .ac, ufDestination: .al,
            origin: "o", destination: "d"),
            luggage: TripLuggageModel(id: UUID(), name: "Mala", litersTotal: .s)
        )

        await #expect(throws: ItemsUseCaseError.invalidQuantity) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
    }

    @Test
    func nilLuggage() async {
        let repository = await MockTripItemsRepository()
        let sut = CreateItemUseCase(repository: repository, idLuggage: UUID())

        let request = CreateItemRequest(
            id: UUID(),
            name: "Camiseta",
            quantity: 2,
            size: 2,
            isEssencial: false,
            trip: TripModel(id: UUID(), name: "Trip", date: Date(), photo: Data(),
            type: .freeTime, itens: [], duration: 10,
            ufOrigin: .ac, ufDestination: .al,
            origin: "o", destination: "d"),
            luggage: nil
        )

        await #expect(throws: ItemsUseCaseError.emptyLuggage) {
            try await sut.execute(request)
        }
        #expect(repository.createdItems.isEmpty)
    }
    @Test
     func nilTrip() async {
         let repository = await MockTripItemsRepository()
         let sut = CreateItemUseCase(repository: repository, idLuggage: UUID())

         let request = CreateItemRequest(
             id: UUID(),
             name: "Camiseta",
             quantity: 2,
             size: 2,
             isEssencial: false,
             trip: nil,
             luggage: TripLuggageModel(id: UUID(), name: "Mala", litersTotal: .s)
         )

         // O guard do trip lança emptyLuggage hoje (erro copiado no use case).
         await #expect(throws: ItemsUseCaseError.emptyLuggage) {
             try await sut.execute(request)
         }
         #expect(repository.createdItems.isEmpty)
     }
  
}
