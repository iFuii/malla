//
//  CreateReminderUseCaseTests.swift
//  MallaTests
//

import Foundation
import Testing
@testable import Malla

struct CreateReminderUseCaseTests {
    
    private func makeSUT() -> (
        sut: CreateReminderUseCase,
        reminderRepo: ReminderUseCaseMocks,
        tripRepo: MockTripRepository
    ) {
        let reminderRepo = ReminderUseCaseMocks()
        let tripRepo = MockTripRepository()
        let sut = CreateReminderUseCase(
            reminderRepository: reminderRepo,
            tripRepository: tripRepo
        )
        return (sut, reminderRepo, tripRepo)
    }
    
    private func makeTrip(id: UUID = UUID()) -> Trip {
        Trip(
            name: "Viagem Teste",
            date: Calendar.current.date(byAdding: .day, value: 10, to: .now)!,
            ufPicture: .ac,
            type: .freeTime,
            duration: 5,
            recurrence: .none,
            ufOrigin: .ac,
            ufDestination: .al,
            origin: "São Paulo",
            destination: "Rio de Janeiro"
        )
    }
    
    @Test("It should create a reminder with trimmed title when data is valid")
    func createSuccess() async throws {
        let (sut, reminderRepo, tripRepo) = makeSUT()
        let tripID = UUID()
        await tripRepo.setTrips([makeTrip(id: tripID)])
        
        let futureDate = Calendar.current.date(byAdding: .day, value: 1, to: .now)!
        let reminderID = UUID()
        let request = CreateReminderRequest(
            id: reminderID,
            date: futureDate,
            time: futureDate,
            title: "do checkin",
            reminderDescription: nil,
            tripID: tripID
        )
        
        let response = try await sut.createReminder(reminder: request)
        let savedReminders = await reminderRepo.createdReminders
        
        #expect(response.id == reminderID)
        #expect(response.title == "Fazer check-in no voo")
        #expect(response.tripID == tripID)
        #expect(savedReminders.count == 1)
        #expect(savedReminders.first?.title == "do checkin")
        #expect(savedReminders.first?.reminderDescription == "")
    }
    
    @Test("It should throw emptyTitle when title has only whitespace")
    func createWithEmptyTitle() async {
        let (sut, reminderRepo, tripRepo) = makeSUT()
        let tripID = UUID()
        await tripRepo.setTrips([makeTrip(id: tripID)])
        
        let futureDate = Calendar.current.date(byAdding: .day, value: 1, to: .now)!
        let request = CreateReminderRequest(
            id: UUID(),
            date: futureDate,
            time: futureDate,
            title: "test",
            reminderDescription: "description",
            tripID: tripID
        )
        
        async #expect(throws: ReminderError.emptyTitle) {
            try await sut.createReminder(reminder: request)
        }
        
        let savedReminders = await reminderRepo.createdReminders
        #expect(savedReminders.isEmpty)
    }
    
    @Test("It should throw dateNotAllowed when scheduled date is in the past")
    func createWithPastDate() async {
        let (sut, reminderRepo, tripRepo) = makeSUT()
        let tripID = UUID()
        await tripRepo.setTrips([makeTrip(id: tripID)])
        
        let pastDate = Calendar.current.date(byAdding: .day, value: -1, to: .now)!
        let request = CreateReminderRequest(
            id: UUID(),
            date: pastDate,
            time: pastDate,
            title: "late reminder",
            reminderDescription: "desc",
            tripID: tripID
        )
        
        async #expect(throws: ReminderError.dateNotAllowed) {
            try await sut.createReminder(reminder: request)
        }
        
        let savedReminders = await reminderRepo.createdReminders
        #expect(savedReminders.isEmpty)
    }
    
    @Test("It should throw tripNotFound when tripID does not exist")
    func createWithNonExistentTrip() async {
        let (sut, reminderRepo, tripRepo) = makeSUT()
        await tripRepo.setTrips([makeTrip(id: UUID())])
        
        let futureDate = Calendar.current.date(byAdding: .day, value: 1, to: .now)!
        let request = CreateReminderRequest(
            id: UUID(),
            date: futureDate,
            time: futureDate,
            title: "take passport",
            reminderDescription: nil,
            tripID: UUID()
        )
        
        async #expect(throws: ReminderError.tripNotFound) {
            try await sut.createReminder(reminder: request)
        }
        
        let savedReminders = await reminderRepo.createdReminders
        #expect(savedReminders.isEmpty)
    }
}
