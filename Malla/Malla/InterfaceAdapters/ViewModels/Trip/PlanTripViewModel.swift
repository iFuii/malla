//
//  PlanTripViewModel.swift
//  Malla
//

import Foundation
import Observation


@MainActor
@Observable
final class PlanTripViewModel {
    
    // MARK: Estado do formulário
    
    var origin = "" {
        didSet {
            guard origin != oldValue else { return }
            scheduleOriginFilter()
        }
    }
    
    var destination = "" {
        didSet {
            guard destination != oldValue else { return }
            scheduleDestinationFilter()
        }
    }
    
    var originUF: UFModel?
    var destinationUF: UFModel?
    var type: TripType?
    var startDate: Date?
    var endDate: Date?
    var selectedLuggageIDs: [UUID] = []
    var reminders: [Reminder] = []
    var repeatChoice: TripRepeatChoice = .never
    
    /// Indica se o usuário está preenchendo o rascunho de um novo lembrete.
    private(set) var isAddingReminder = false
    /// Título digitado no rascunho de um novo lembrete antes da confirmação.
    var draftReminderName = ""
    /// Antecedência selecionada para o rascunho de um novo lembrete.
    var draftReminderOffset: TripReminderOffset = .oneDay
    
    private(set) var originCities: [Municipality] = []
    private(set) var destinationCities: [Municipality] = []
    private(set) var filteredOriginCities: [Municipality] = []
    private(set) var filteredDestinationCities: [Municipality] = []
    private(set) var isLoadingOriginCities = false
    private(set) var isLoadingDestinationCities = false
    private(set) var originCitiesError: String?
    private(set) var destinationCitiesError: String?
    
    /// [NOVO] Toggle "Ida e volta" (ligado por padrão). Desligado = viagem só de ida.
    var isRoundTrip = true

    private(set) var availableLuggage: [Luggage] = []
    private(set) var errorMessage: String?
    private(set) var state: ScreenLoadState
    
    static let ufOptions: [UFModel] = UFModel.allCases
    private static let maxSuggestedCities = 25
    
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
    
    private var originFilterTask: Task<Void, Never>?
    private var destinationFilterTask: Task<Void, Never>?
    private var originFetchTask: Task<Void, Never>?
    private var destinationFetchTask: Task<Void, Never>?
    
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
        isRoundTrip = trip.isRoundTrip
    }
    
    // MARK: Localidades (UF e Cidades)
    
    private struct IndexedCity: Sendable {
        let municipality: Municipality
        let normalizedName: String
    }
    
    private var indexedOriginCities: [IndexedCity] = []
    private var indexedDestinationCities: [IndexedCity] = []
    
    func updateOriginUF(_ newUF: UFModel?) async {
        guard originUF != newUF else { return }
        originFetchTask?.cancel()
        originFilterTask?.cancel()
        originUF = newUF
        origin = ""
        await fetchOriginCities()
    }
    
    func updateDestinationUF(_ newUF: UFModel?) async {
        guard destinationUF != newUF else { return }
        destinationFetchTask?.cancel()
        destinationFilterTask?.cancel()
        destinationUF = newUF
        destination = ""
        await fetchDestinationCities()
    }
    
    func fetchOriginCities() async {
        guard let originUF else {
            originCities = []
            indexedOriginCities = []
            filteredOriginCities = []
            originCitiesError = nil
            return
        }
        
        originFetchTask?.cancel()
        isLoadingOriginCities = true
        originCitiesError = nil
        
        let task = Task {
            do {
                let cities = try await getCities.execute(uf: originUF)
                guard !Task.isCancelled else { return }
                
                let indexed = await Task.detached(priority: .userInitiated) {
                    Self.buildIndex(from: cities)
                }.value
                
                originCities = cities
                indexedOriginCities = indexed
                filteredOriginCities = Self.filterIndexed(indexed, with: origin)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                originCities = []
                indexedOriginCities = []
                filteredOriginCities = []
                originCitiesError = "Não foi possível carregar as cidades. Digite manualmente abaixo."
            }
            isLoadingOriginCities = false
        }
        
        originFetchTask = task
        await task.value
    }
    
    func fetchDestinationCities() async {
        guard let destinationUF else {
            destinationCities = []
            indexedDestinationCities = []
            filteredDestinationCities = []
            destinationCitiesError = nil
            return
        }
        
        destinationFetchTask?.cancel()
        isLoadingDestinationCities = true
        destinationCitiesError = nil
        
        let task = Task {
            do {
                let cities = try await getCities.execute(uf: destinationUF)
                guard !Task.isCancelled else { return }
                
                let indexed = await Task.detached(priority: .userInitiated) {
                    Self.buildIndex(from: cities)
                }.value
                destinationCities = cities
                indexedDestinationCities = indexed
                filteredDestinationCities = Self.filterIndexed(indexed, with: destination)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                destinationCities = []
                indexedDestinationCities = []
                filteredDestinationCities = []
                destinationCitiesError = "Não foi possível carregar as cidades. Digite manualmente abaixo."
            }
            isLoadingDestinationCities = false
        }
        
        destinationFetchTask = task
        await task.value
    }
    
    private func scheduleOriginFilter() {
        originFilterTask?.cancel()
        let currentQuery = origin
        let snapshot = indexedOriginCities
        
        originFilterTask = Task {
            try? await Task.sleep(for: .milliseconds(180))
            guard !Task.isCancelled else { return }
            filteredOriginCities = Self.filterIndexed(snapshot, with: currentQuery)
        }
    }
    
    private func scheduleDestinationFilter() {
        destinationFilterTask?.cancel()
        let currentQuery = destination
        let snapshot = indexedDestinationCities
        
        destinationFilterTask = Task {
            try? await Task.sleep(for: .milliseconds(180))
            guard !Task.isCancelled else { return }
            filteredDestinationCities = Self.filterIndexed(snapshot, with: currentQuery)
        }
    }
    
    // Mantidos para compatibilidade caso sua View ainda chame estes métodos diretamente
    func filteredOriginCities(query: String) -> [Municipality] {
        Self.filterIndexed(indexedOriginCities, with: query)
    }
    
    func filteredDestinationCities(query: String) -> [Municipality] {
        Self.filterIndexed(indexedDestinationCities, with: query)
    }
    
    private static func filterIndexed(
        _ cities: [IndexedCity],
        with query: String,
        limit: Int = maxSuggestedCities
    ) -> [Municipality] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return Array(cities.prefix(limit).map(\.municipality))
        }
        
        let normalizedQuery = normalize(trimmed)
        var matches: [Municipality] = []
        matches.reserveCapacity(min(limit, cities.count))
        
        for item in cities where item.normalizedName.contains(normalizedQuery) {
            matches.append(item.municipality)
            if matches.count == limit { break }
        }
        return matches
    }
    
    private static let ptBRLocale = Locale(identifier: "pt_BR")
    
    private nonisolated static func normalize(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: ptBRLocale)
    }
    
    private nonisolated static func buildIndex(from cities: [Municipality]) -> [IndexedCity] {
        cities.map { IndexedCity(municipality: $0, normalizedName: normalize($0.name)) }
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
    
    /// Inicia o rascunho de um novo lembrete com o campo vazio e antecedência padrão.
    ///
    /// Caso exista um rascunho em andamento, ele é confirmado antes de abrir o novo campo.
    func startAddingReminder() {
        commitReminderDraft()
        draftReminderName = ""
        draftReminderOffset = .oneDay
        isAddingReminder = true
    }
    
    /// Cancela o rascunho atual de lembrete sem adicioná-lo à lista.
    func cancelAddingReminder() {
        isAddingReminder = false
        draftReminderName = ""
        draftReminderOffset = .oneDay
    }
    
    /// Confirma o rascunho atual, adicionando o lembrete à lista quando o nome sanitizado não está vazio.
    ///
    /// Nomes totalmente em branco são ignorados, mantendo a regra de domínio de ``Reminder``.
    func commitReminderDraft() {
        guard isAddingReminder else { return }
        let cleanName = Self.sanitizeReminderName(draftReminderName)
        let selectedOffset = draftReminderOffset
        cancelAddingReminder()
        guard !cleanName.isEmpty else { return }
        
        let id = UUID()
        reminders.append(
            Reminder(
                id: id,
                date: .now,
                time: .now,
                title: cleanName,
                reminderDescription: "",
                tripID: existing?.id ?? UUID(),
                offset: selectedOffset
            )
        )
        updateReminderDate(id)
    }
    
    /// Remove um lembrete da lista pelo seu identificador.
    ///
    /// - Parameter id: Identificador único do lembrete a ser removido.
    func removeReminder(_ id: UUID) { reminders.removeAll { $0.id == id } }
    
    /// Atualiza o título de um lembrete existente durante a edição do formulário.
    ///
    /// - Parameters:
    ///   - id: Identificador único do lembrete a ser atualizado.
    ///   - name: Novo nome digitado para o lembrete.
    func updateReminderName(id: UUID, name: String) {
        guard let index = reminders.firstIndex(where: { $0.id == id }) else { return }
        reminders[index].title = name
    }
    
    /// Sanitiza o título de um lembrete existente ao finalizar a edição do campo.
    ///
    /// - Parameter id: Identificador único do lembrete editado.
    func commitReminderName(id: UUID) {
        guard let index = reminders.firstIndex(where: { $0.id == id }) else { return }
        reminders[index].title = Self.sanitizeReminderName(reminders[index].title)
    }
    
    /// Atualiza a antecedência do alerta de um lembrete existente e recalcula sua data/hora.
    ///
    /// - Parameters:
    ///   - id: Identificador único do lembrete.
    ///   - offset: Nova antecedência selecionada.
    func setReminderOffset(_ id: UUID, _ offset: TripReminderOffset) {
        guard let index = reminders.firstIndex(where: { $0.id == id }) else { return }
        reminders[index].offset = offset
        updateReminderDate(id)
    }
    
    func refreshReminderDates() { reminders.map(\.id).forEach(updateReminderDate) }
    
    private static func sanitizeReminderName(_ name: String) -> String {
        name
            .replacingOccurrences(of: "\r", with: " ")
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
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
        commitReminderDraft()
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
        trip.isRoundTrip = isRoundTrip
        let savedTripID = trip.id
        trip.reminders = reminders.compactMap { reminder in
            guard reminder.offset != TripReminderOffset.none else { return nil }
            let cleanTitle = Self.sanitizeReminderName(reminder.title)
            guard !cleanTitle.isEmpty else { return nil }
            var copy = reminder
            copy.tripID = savedTripID
            copy.title = cleanTitle
            return copy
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
