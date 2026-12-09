//
//  SwiftDataMappersTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

/// Unit tests for SwiftData entity-model mappers and ``ReminderDateComposer``.
@Suite("SwiftData Mappers & ReminderDateComposer")
@MainActor
struct SwiftDataMappersTests {

    @Test("LuggageMapper maps toModel, toEntity, apply, and falls back unknown type to rodinhas")
    func luggageMapperRoundTrip() {
        let original = Luggage(
            id: UUID(),
            name: "Mala Azul",
            liters: .l,
            occupation: 12.5,
            type: .mochila
        )

        let model = LuggageMapper.toModel(original)
        let mappedOriginal = LuggageMapper.toEntity(model)
        #expect(mappedOriginal.id == original.id)
        #expect(mappedOriginal.name == original.name)
        #expect(mappedOriginal.liters == original.liters)
        #expect(mappedOriginal.occupation == original.occupation)
        #expect(mappedOriginal.type == original.type)

        let updated = Luggage(
            id: original.id,
            name: "Mala Verde",
            liters: .xl,
            occupation: 20.0,
            type: .maoDeBordo
        )
        LuggageMapper.apply(updated, to: model)
        let mappedUpdated = LuggageMapper.toEntity(model)
        #expect(mappedUpdated.id == updated.id)
        #expect(mappedUpdated.name == updated.name)
        #expect(mappedUpdated.liters == updated.liters)
        #expect(mappedUpdated.occupation == updated.occupation)
        #expect(mappedUpdated.type == updated.type)

        model.typeRawValue = "legacy_unknown"
        #expect(LuggageMapper.toEntity(model).type == .rodinhas)
    }

    @Test("TripItemMapper preserves all domain flags including isCustom, isReturn, luggageID, and tripID")
    func tripItemMapperRoundTrip() {
        let luggageID = UUID()
        let tripID = UUID()
        let item = Items(
            id: UUID(),
            name: "Camisetas",
            quantity: 4,
            size: 1.5,
            isEssencial: true,
            isChecked: true,
            isReturn: true,
            isCustom: true,
            luggageID: luggageID,
            tripID: tripID
        )

        let model = TripItemMapper.toModel(item)
        let luggageModel = TripLuggageModel(
            id: luggageID,
            name: "Mala",
            litersTotal: .m,
            trip: nil,
            itens: [model]
        )
        model.luggage = luggageModel

        #expect(model.tripID == tripID)
        #expect(TripItemMapper.toEntity(model) == item)
    }

    @Test("TripMapper and ReminderMapper map trip fields and reminders accurately")
    func tripAndReminderMapperRoundTrip() {
        let tripID = UUID()
        let reminder = Reminder(
            id: UUID(),
            date: Date(timeIntervalSince1970: 1_800_000_000),
            time: Date(timeIntervalSince1970: 1_800_003_600),
            title: "Check-in",
            reminderDescription: "Online",
            tripID: tripID,
            offset: .oneDay
        )
        let trip = Trip(
            id: tripID,
            name: "Recife",
            date: Date(timeIntervalSince1970: 1_800_100_000),
            ufPicture: .pe,
            type: .work,
            duration: 5,
            recurrence: .monthly(day: 10),
            ufOrigin: .sp,
            ufDestination: .pe,
            origin: "São Paulo",
            destination: "Recife",
            luggageIDs: [UUID()],
            reminders: [reminder],
            isReturnCompleted: true,
            isRoundTrip: false
        )

        let model = TripMapper.toModel(trip)
        let mapped = TripMapper.toEntity(model)
        #expect(mapped == trip)

        var edited = trip
        edited.destination = "Olinda"
        edited.isRoundTrip = true
        TripMapper.apply(edited, to: model)
        #expect(model.destination == "Olinda")
        #expect(model.isRoundTrip == true)
    }

    @Test("TripLuggageMapper maps tripID and items, and throws emptyTrip when trip is missing")
    func tripLuggageMapperRoundTripAndError() throws {
        let tripModel = TripModel(
            id: UUID(),
            name: "Salvador",
            date: .now,
            UFPicture: .ba,
            type: .freeTime,
            duration: 3,
            ufOrigin: .sp,
            ufDestination: .ba,
            origin: "São Paulo",
            destination: "Salvador"
        )
        let itemModel = TripItemModel(id: UUID(), name: "Chinelo", quantity: 1, size: 1.5, isEssencial: false)
        let entity = TripLuggage(
            id: UUID(),
            name: "Mala Principal",
            litersTotal: .m,
            tripID: tripModel.id,
            items: [TripItemMapper.toEntity(itemModel)]
        )

        let model = TripLuggageMapper.toModel(entity, trip: tripModel, items: [itemModel])
        itemModel.luggage = model

        let mapped = try TripLuggageMapper.toEntity(model)
        #expect(mapped.id == entity.id)
        #expect(mapped.tripID == tripModel.id)
        #expect(mapped.items.map(\.id) == [itemModel.id])

        let orphan = TripLuggageModel(id: UUID(), name: "Órfã", litersTotal: .s, trip: nil, itens: [])
        #expect(throws: TripLuggageUseCaseError.emptyTrip) {
            _ = try TripLuggageMapper.toEntity(orphan)
        }
    }

    @Test("ReminderDateComposer combines calendar day with wall-clock hour and minute")
    func reminderDateComposerCombinesDateAndTime() throws {
        let calendar = Calendar.current
        let date = try #require(calendar.date(from: DateComponents(year: 2027, month: 5, day: 12, hour: 0, minute: 0)))
        let time = try #require(calendar.date(from: DateComponents(year: 2001, month: 1, day: 1, hour: 14, minute: 35)))

        let combined = ReminderDateComposer.combine(date: date, time: time)
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: combined)

        #expect(parts.year == 2027)
        #expect(parts.month == 5)
        #expect(parts.day == 12)
        #expect(parts.hour == 14)
        #expect(parts.minute == 35)
    }

    @Test("UFModel photoAssetName matches goias asset name")
    func ufGoiasPhotoAssetName() {
        #expect(UFModel.go.photoAssetName == "goias")
    }
}
