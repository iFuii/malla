//
//  PlanTripViewModel.swift
//  Malla
//

import Foundation
import Observation

enum TripRepeatChoice: String, CaseIterable, Identifiable {
    case never = "Nunca"
    case daily = "Todos os dias"
    case weekly = "Todas as semanas"
    case monthly = "Todos os meses"
    case yearly = "Todos os anos"
    
    var id: String { rawValue }
    
    init(recurrence: RecurrenceModel?) {
        switch recurrence {
            case .daily: self = .daily
            case .weekly: self = .weekly
            case .monthly: self = .monthly
            case .yearly: self = .yearly
            case nil: self = .never
        }
    }
}

@MainActor
@Observable
final class PlanTripViewModel {
    
    // MARK: Estado do formulário
    
    var origin = ""
    var destination = ""
    var originUF: UFModel?
    var destinationUF: UFModel?
    var type: TripType?
    var startDate: Date?
    var endDate: Date?
    var selectedLuggageIDs: [UUID] = []
    var reminders: [Reminder] = []
    var repeatChoice: TripRepeatChoice = .never
    
    private(set) var originCities: [Municipality] = []
    private(set) var destinationCities: [Municipality] = []
    private(set) var isLoadingOriginCities = false
    private(set) var isLoadingDestinationCities = false
    private(set) var originCitiesError: String?
    private(set) var destinationCitiesError: String?
    
    private(set) var availableLuggage: [Luggage] = []
    private(set) var errorMessage: String?
    private(set) var state: ScreenLoadState
    
    static let ufOptions: [UFModel] = UFModel.allCases
    
    // MARK: Dependências (protocolos = portas dos Use Cases)
    
    private let tripID: UUID?
    private var existing: Trip?
    private let getTrips: any GetTripInputBoudary
    private let createTrip: any CreateTripInputBoundary
    private let updateTrip: any UpdateTripInputBoundary
    private let getLuggage: any GetLuggageInputBoundary
    private let getCities: any GetCitiesInputBoundary
    private let generateChecklist: GenerateChecklistUseCase
    private let estimateLuggage: EstimateLuggageUseCase
    
    init(
        tripID: UUID?,
        getTrips: any GetTripInputBoudary,
        createTrip: any CreateTripInputBoundary,
        updateTrip: any UpdateTripInputBoundary,
        getLuggage: any GetLuggageInputBoundary,
        getCities: any GetCitiesInputBoundary,
        generateChecklist: GenerateChecklistUseCase = GenerateChecklistUseCase(),
        estimateLuggage: EstimateLuggageUseCase = EstimateLuggageUseCase()
    ) {
        self.tripID = tripID
        self.getTrips = getTrips
        self.createTrip = createTrip
        self.updateTrip = updateTrip
        self.getLuggage = getLuggage
        self.getCities = getCities
        self.generateChecklist = generateChecklist
        self.estimateLuggage = estimateLuggage
        self.state = tripID == nil ? .ready : .loading
    }
    
    // MARK: Carregamento
    
    func load() async {
        if let tripID, existing == nil {
            let trips = (try? await getTrips.getTrip()) ?? []
            guard let found = trips.first(where: { $0.id == tripID }) else {
                state = .notFound
                return
            }
            fill(from: found)
            async let loadOrigin: Void = fetchOriginCities()
            async let loadDestination: Void = fetchDestinationCities()
            _ = await (loadOrigin, loadDestination)
        }
        await loadLuggage()
        state = .ready
    }
    
    func loadLuggage() async {
        let previousIDs = Set(availableLuggage.map(\.id))
        availableLuggage = (try? await getLuggage.getAllLuggages()) ?? []
        selectedLuggageIDs.removeAll { id in !availableLuggage.contains { $0.id == id } }
        if !isEditing, selectedLuggageIDs.isEmpty,
           let newlyCreated = availableLuggage.first(where: { !previousIDs.contains($0.id) }) {
            selectedLuggageIDs = [newlyCreated.id]
        }
    }
    
    private func fill(from trip: Trip) {
        existing = trip
        origin = trip.origin
        destination = trip.destination
        originUF = trip.ufOrigin
        destinationUF = trip.ufDestination
        type = trip.type
        startDate = trip.date
        endDate = trip.endDate
        selectedLuggageIDs = trip.luggageIDs
        reminders = trip.reminders
        repeatChoice = TripRepeatChoice(recurrence: trip.recurrence)
    }
    
    // MARK: Localidades (UF e Cidades)
    
    func updateOriginUF(_ newUF: UFModel?) async {
        guard originUF != newUF else { return }
        originUF = newUF
        origin = ""
        await fetchOriginCities()
    }
    
    func updateDestinationUF(_ newUF: UFModel?) async {
        guard destinationUF != newUF else { return }
        destinationUF = newUF
        destination = ""
        await fetchDestinationCities()
    }
    
    func fetchOriginCities() async {
        guard let originUF else {
            originCities = []
            originCitiesError = nil
            return
        }
        isLoadingOriginCities = true
        originCitiesError = nil
        defer { isLoadingOriginCities = false }
        
        do {
            originCities = try await getCities.execute(uf: originUF)
        } catch is CancellationError {
            return
        } catch {
            originCities = []
            originCitiesError = "Não foi possível carregar as cidades. Digite manualmente abaixo."
        }
    }
    
    func fetchDestinationCities() async {
        guard let destinationUF else {
            destinationCities = []
            destinationCitiesError = nil
            return
        }
        isLoadingDestinationCities = true
        destinationCitiesError = nil
        defer { isLoadingDestinationCities = false }
        
        do {
            destinationCities = try await getCities.execute(uf: destinationUF)
        } catch is CancellationError {
            return
        } catch {
            destinationCities = []
            destinationCitiesError = "Não foi possível carregar as cidades. Digite manualmente abaixo."
        }
    }
    
    func filteredOriginCities(query: String) -> [Municipality] {
        filterCities(originCities, with: query)
    }
    
    func filteredDestinationCities(query: String) -> [Municipality] {
        filterCities(destinationCities, with: query)
    }
    
    private func filterCities(_ cities: [Municipality], with query: String) -> [Municipality] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return cities }
        let normalizedQuery = normalize(trimmed)
        return cities.filter { normalize($0.name).contains(normalizedQuery) }
    }
    
    private func normalize(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pt_BR"))
    }
    
    // MARK: Derivados
    
    var isEditing: Bool { tripID != nil }
    
    var duration: Int {
        guard let startDate, let endDate else { return 1 }
        return max((Calendar.current.dateComponents([.day], from: startDate, to: endDate).day ?? 0) + 1, 1)
    }
    
    var selectedBags: [Luggage] {
        selectedLuggageIDs.compactMap { id in availableLuggage.first { $0.id == id } }
    }
    
    var isValid: Bool {
        !destination.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        && originUF != nil
        && destinationUF != nil
        && startDate != nil
        && type != nil
        && !selectedBags.isEmpty
    }
    
    var assessment: LuggageAssessment? {
        guard startDate != nil, let type, !selectedBags.isEmpty else { return nil }
        return estimateLuggage.execute(days: duration, type: type, luggage: selectedBags)
    }
    
    // MARK: Bagagens
    
    func setSelectedLuggageIDs(_ ids: [UUID]) {
        selectedLuggageIDs = ids.filter { id in availableLuggage.contains { $0.id == id } }
    }
    
    // MARK: Lembretes
    
    func addReminder() {
        let id = UUID()
        reminders.append(Reminder(id: id, date: .now, time: .now, title: "Alerta",
                                  reminderDescription: "", tripID: existing?.id ?? UUID(), offset: .oneDay))
        updateReminderDate(id)
    }
    
    func removeReminder(_ id: UUID) { reminders.removeAll { $0.id == id } }
    
    func setReminderOffset(_ id: UUID, _ offset: TripReminderOffset) {
        guard let index = reminders.firstIndex(where: { $0.id == id }) else { return }
        reminders[index].offset = offset
        updateReminderDate(id)
    }
    
    func refreshReminderDates() { reminders.map(\.id).forEach(updateReminderDate) }
    
    private func updateReminderDate(_ id: UUID) {
        guard let startDate, let index = reminders.firstIndex(where: { $0.id == id }),
              let minutes = reminders[index].offset?.minutes else { return }
        let calendar = Calendar.current
        let eventDate = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: startDate) ?? startDate
        let fireDate = calendar.date(byAdding: .minute, value: -minutes, to: eventDate) ?? eventDate
        reminders[index].date = calendar.startOfDay(for: fireDate)
        reminders[index].time = calendar.date(from: calendar.dateComponents([.hour, .minute], from: fireDate)) ?? fireDate
    }
    
    // MARK: Salvar
    
    func generateList() async -> Trip? {
        guard isValid, let startDate, let type, let originUF, let destinationUF else { return nil }
        errorMessage = nil
        
        var trip = existing ?? Trip(
            name: "", date: startDate, ufPicture: destinationUF, type: type, duration: duration,
            recurrence: nil, ufOrigin: originUF, ufDestination: destinationUF, origin: "", destination: ""
        )
        let oldLuggage = trip.luggageIDs
        let oldDate = trip.date
        let oldDuration = trip.duration
        let oldType = trip.type
        
        let cleanDestination = destination.trimmingCharacters(in: .whitespacesAndNewlines)
        trip.name = cleanDestination
        trip.origin = origin.trimmingCharacters(in: .whitespacesAndNewlines)
        trip.destination = cleanDestination
        trip.date = startDate
        trip.duration = duration
        trip.type = type
        trip.ufOrigin = originUF
        trip.ufDestination = destinationUF
        trip.ufPicture = destinationUF
        trip.luggageIDs = selectedLuggageIDs
        let savedTripID = trip.id
        trip.reminders = reminders.filter { $0.offset != TripReminderOffset.none }.map { reminder in
            var reminder = reminder
            reminder.tripID = savedTripID
            return reminder
        }
        trip.recurrence = recurrence(for: repeatChoice, date: startDate)
        
        let needsRegeneration = existing == nil || oldLuggage != trip.luggageIDs || oldDate != startDate
        || oldDuration != duration || oldType != type
        
        if existing == nil {
            trip.items = generateChecklist.execute(for: trip)
        } else if trip.returnItems != nil {
            let validIDs = Set(trip.luggageIDs)
            trip.returnItems = trip.returnItems?.map { item in
                var copy = item
                if let luggageID = copy.luggageID, !validIDs.contains(luggageID) {
                    copy.luggageID = trip.luggageIDs.first
                }
                return copy
            }
        } else if needsRegeneration {
            trip.items = generateChecklist.execute(for: trip)
        }
        
        do {
            if existing == nil { try await createTrip.createTrip(trip) }
            else { try await updateTrip.updateTrip(trip) }
            return trip
        } catch {
            errorMessage = (error as? TripError)?.errorDescription
            ?? "Não foi possível salvar a viagem. Tente novamente."
            return nil
        }
    }
    
    private func recurrence(for choice: TripRepeatChoice, date: Date) -> RecurrenceModel? {
        let calendar = Calendar.current
        switch choice {
            case .never: return nil
            case .daily: return .daily
            case .weekly: return .weekly(weekday: calendar.component(.weekday, from: date))
            case .monthly: return .monthly(day: calendar.component(.day, from: date))
            case .yearly:
                return .yearly(month: calendar.component(.month, from: date), day: calendar.component(.day, from: date))
        }
    }
}
