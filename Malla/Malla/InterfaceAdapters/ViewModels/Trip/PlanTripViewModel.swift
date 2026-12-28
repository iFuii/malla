//
//  PlanTripViewModel.swift
//  Malla
//

import Foundation
import Observation


/// View model managing the trip creation and editing form, city autocomplete, luggage
/// capacity assessment, reminder scheduling, and default checklist generation.
@MainActor
@Observable
final class PlanTripViewModel {
    
    // MARK: Estado do formulário
    
    /// Selected origin city name; updates trigger debounced city filtering.
    var origin = "" {
        didSet {
            guard origin != oldValue else { return }
            scheduleOriginFilter()
        }
    }
    
    /// Selected destination city name; updates trigger debounced city filtering.
    var destination = "" {
        didSet {
            guard destination != oldValue else { return }
            scheduleDestinationFilter()
        }
    }
    
    /// Selected Brazilian origin state (UF).
    var originUF: UFModel?
    /// Selected Brazilian destination state (UF).
    var destinationUF: UFModel?
    /// Trip purpose selected by the user.
    var type: TripType?
    /// Outbound departure date; changes automatically recalculate reminder trigger dates.
    var startDate: Date? {
        didSet {
            guard startDate != oldValue else { return }
            refreshReminderDates()
        }
    }
    /// Last day of the planned period, independent of the itinerary.
    var endDate: Date?
    /// Ordered identifiers of luggages assigned to the trip.
    var selectedLuggageIDs: [UUID] = []
    /// Draft and persisted reminders configured for this trip.
    var reminders: [Reminder] = []
    /// Disabling alerts keeps the reminder titles and lead times available for reuse.
    var remindersEnabled = false
    /// Recurrence choice shown in the trip repetition picker.
    var repeatChoice: TripRepeatChoice = .never
    
    private(set) var originCities: [Municipality] = []
    private(set) var destinationCities: [Municipality] = []
    private(set) var filteredOriginCities: [Municipality] = []
    private(set) var filteredDestinationCities: [Municipality] = []
    private(set) var isLoadingOriginCities = false
    private(set) var isLoadingDestinationCities = false
    private(set) var originCitiesError: String?
    private(set) var destinationCitiesError: String?
    private var didLoadLuggage = false
    
    /// Whether the trip is round-trip (`true` by default) or outbound-only (`false`).
    var isRoundTrip = true

    private(set) var availableLuggage: [Luggage] = []
    private(set) var errorMessage: String?
    private var hasAttemptedGeneration = false
    private(set) var state: ScreenLoadState
    
    static let ufOptions: [UFModel] = UFModel.allCases
    private nonisolated static let maxSuggestedCities = 25
    
    // MARK: Dependências (protocolos = portas dos Use Cases)
    
    private let tripID: UUID?
    private var existing: Trip?
    private let getTrips: any GetTripInputBoundary
    private let createTrip: any CreateTripInputBoundary
    private let updateTrip: any UpdateTripInputBoundary
    private let getLuggage: any GetLuggageInputBoundary
    private let getCities: any GetCitiesInputBoundary
    private let createTripItem: (any CreateItemInputBoundary)?
    private let generateChecklist: GenerateChecklistUseCase
    private let estimateLuggage: EstimateLuggageUseCase
    
    private var originFilterTask: Task<Void, Never>?
    private var destinationFilterTask: Task<Void, Never>?
    private var originFetchTask: Task<Void, Never>?
    private var destinationFetchTask: Task<Void, Never>?

    isolated deinit {
        originFilterTask?.cancel()
        destinationFilterTask?.cancel()
        originFetchTask?.cancel()
        destinationFetchTask?.cancel()
    }
    
    /// Creates the trip planning view model.
    ///
    /// - Parameters:
    ///   - tripID: Existing trip identifier when editing, or `nil` when creating a new trip.
    ///   - getTrips: Boundary used to fetch existing trips.
    ///   - createTrip: Boundary used to persist new trips.
    ///   - updateTrip: Boundary used to update existing trips.
    ///   - getLuggage: Boundary used to list registered luggages.
    ///   - getCities: Boundary used to fetch municipalities by state.
    ///   - createTripItem: Optional boundary used to persist default generated checklist items.
    ///   - generateChecklist: Pure use case generating default essential and extra checklist items.
    ///   - estimateLuggage: Pure use case estimating luggage capacity fit.
    init(
        tripID: UUID?,
        getTrips: any GetTripInputBoundary,
        createTrip: any CreateTripInputBoundary,
        updateTrip: any UpdateTripInputBoundary,
        getLuggage: any GetLuggageInputBoundary,
        getCities: any GetCitiesInputBoundary,
        createTripItem: (any CreateItemInputBoundary)? = nil,
        generateChecklist: GenerateChecklistUseCase = GenerateChecklistUseCase(),
        estimateLuggage: EstimateLuggageUseCase = EstimateLuggageUseCase()
    ) {
        self.tripID = tripID
        self.getTrips = getTrips
        self.createTrip = createTrip
        self.updateTrip = updateTrip
        self.getLuggage = getLuggage
        self.getCities = getCities
        self.createTripItem = createTripItem
        self.generateChecklist = generateChecklist
        self.estimateLuggage = estimateLuggage
        self.state = tripID == nil ? .ready : .loading
    }
    
    // MARK: Carregamento
    
    /// Starts a draft from the saved details without reloading or persisting the trip.
    func prepareForDetails(_ trip: Trip, luggage: [Luggage]) {
        guard tripID == trip.id else { return }
        fill(from: trip)
        availableLuggage = luggage
        didLoadLuggage = true
        state = .ready
    }

    private var didStartLoadingCities = false

    /// The shared editor outlives its tab. Reloading the form would overwrite its draft.
    func loadEditorCities() async {
        guard !didStartLoadingCities else { return }
        didStartLoadingCities = true
        async let origin: Void = fetchOriginCities()
        async let destination: Void = fetchDestinationCities()
        _ = await (origin, destination)
    }

    /// Loads a standalone planning form.
    func load() async {
        if let tripID, existing == nil {
            do {
                guard let found = try await getTrips.getTrip().first(where: { $0.id == tripID }) else {
                    state = .notFound
                    return
                }
                fill(from: found)
                errorMessage = nil
            } catch {
                errorMessage = "Não foi possível carregar a viagem."
                state = .notFound
                return
            }
            await loadEditorCities()
        }
        await loadLuggage()
        state = .ready
    }

    /// Reloads available registered luggages and preserves valid selections.
    @discardableResult
    func loadLuggage() async -> Bool {
        let previousIDs = Set(availableLuggage.map(\.id))
        let hadLoadedBefore = didLoadLuggage
        do {
            availableLuggage = try await getLuggage.getAllLuggages() ?? []
        } catch {
            errorMessage = "Não foi possível carregar as bagagens."
            return false
        }
        selectedLuggageIDs.removeAll { id in !availableLuggage.contains { $0.id == id } }
        let createdIDs = availableLuggage.map(\.id).filter { !previousIDs.contains($0) }
        if hadLoadedBefore {
            for id in createdIDs where !selectedLuggageIDs.contains(id) {
                selectedLuggageIDs.append(id)
            }
        } else if !isEditing, selectedLuggageIDs.isEmpty, let newlyCreated = createdIDs.first {
            selectedLuggageIDs = [newlyCreated]
        }
        didLoadLuggage = true
        return true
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
        remindersEnabled = trip.remindersEnabled
        repeatChoice = TripRepeatChoice(recurrence: trip.recurrence)
        isRoundTrip = trip.isRoundTrip
    }
    
    // MARK: Localidades (UF e Cidades)
    
    /// Cached municipality entry paired with its accent-folded lowercase name.
    private struct IndexedCity: Sendable {
        let municipality: Municipality
        let normalizedName: String
    }
    
    private var indexedOriginCities: [IndexedCity] = []
    private var indexedDestinationCities: [IndexedCity] = []
    
    /// Updates the origin state, clears the selected origin city, and fetches its municipalities.
    func updateOriginUF(_ newUF: UFModel?) async {
        guard originUF != newUF else { return }
        originFetchTask?.cancel()
        originFilterTask?.cancel()
        originUF = newUF
        origin = ""
        await fetchOriginCities()
    }
    
    /// Updates the destination state, clears the selected destination city, and fetches its municipalities.
    func updateDestinationUF(_ newUF: UFModel?) async {
        guard destinationUF != newUF else { return }
        destinationFetchTask?.cancel()
        destinationFilterTask?.cancel()
        destinationUF = newUF
        destination = ""
        await fetchDestinationCities()
    }
    
    /// Fetches and indexes municipalities for ``originUF``.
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
        
        let task = Task { [weak self] in
            guard let self else { return }
            do {
                let cities = try await self.getCities.execute(uf: originUF)
                guard !Task.isCancelled else { return }
                
                let indexed = await Task.detached(priority: .userInitiated) {
                    Self.buildIndex(from: cities)
                }.value
                guard !Task.isCancelled else { return }
                
                self.originCities = cities
                self.indexedOriginCities = indexed
                self.filteredOriginCities = Self.filterIndexed(indexed, with: self.origin)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                self.originCities = []
                self.indexedOriginCities = []
                self.filteredOriginCities = []
                self.originCitiesError = "Não foi possível carregar as cidades. Digite manualmente abaixo."
            }
            self.isLoadingOriginCities = false
        }
        
        originFetchTask = task
        await task.value
    }
    
    /// Fetches and indexes municipalities for ``destinationUF``.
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
        
        let task = Task { [weak self] in
            guard let self else { return }
            do {
                let cities = try await self.getCities.execute(uf: destinationUF)
                guard !Task.isCancelled else { return }
                
                let indexed = await Task.detached(priority: .userInitiated) {
                    Self.buildIndex(from: cities)
                }.value
                guard !Task.isCancelled else { return }
                
                self.destinationCities = cities
                self.indexedDestinationCities = indexed
                self.filteredDestinationCities = Self.filterIndexed(indexed, with: self.destination)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                self.destinationCities = []
                self.indexedDestinationCities = []
                self.filteredDestinationCities = []
                self.destinationCitiesError = "Não foi possível carregar as cidades. Digite manualmente abaixo."
            }
            self.isLoadingDestinationCities = false
        }
        
        destinationFetchTask = task
        await task.value
    }
    
    private func scheduleOriginFilter() {
        originFilterTask?.cancel()
        let currentQuery = origin
        let snapshot = indexedOriginCities
        
        originFilterTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(180))
            guard !Task.isCancelled, let self else { return }
            self.filteredOriginCities = Self.filterIndexed(snapshot, with: currentQuery)
        }
    }
    
    private func scheduleDestinationFilter() {
        destinationFilterTask?.cancel()
        let currentQuery = destination
        let snapshot = indexedDestinationCities
        
        destinationFilterTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(180))
            guard !Task.isCancelled, let self else { return }
            self.filteredDestinationCities = Self.filterIndexed(snapshot, with: currentQuery)
        }
    }
    
    // Mantidos para compatibilidade caso sua View ainda chame estes métodos diretamente
    func filteredOriginCities(query: String) -> [Municipality] {
        Self.filterIndexed(indexedOriginCities, with: query)
    }

    func filteredDestinationCities(query: String) -> [Municipality] {
        Self.filterIndexed(indexedDestinationCities, with: query)
    }

    /// Creates a ``CitySearchViewModel`` preloaded with the currently fetched origin cities.
    func makeOriginCitySearchViewModel() -> CitySearchViewModel {
        CitySearchViewModel(
            getCities: getCities,
            preloadedCities: originCities,
            errorMessage: originCitiesError
        )
    }

    /// Creates a ``CitySearchViewModel`` preloaded with the currently fetched destination cities.
    func makeDestinationCitySearchViewModel() -> CitySearchViewModel {
        CitySearchViewModel(
            getCities: getCities,
            preloadedCities: destinationCities,
            errorMessage: destinationCitiesError
        )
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
    
    private nonisolated static let ptBRLocale = Locale(identifier: "pt_BR")
    
    private nonisolated static func normalize(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: ptBRLocale)
    }
    
    private nonisolated static func buildIndex(from cities: [Municipality]) -> [IndexedCity] {
        cities.map { IndexedCity(municipality: $0, normalizedName: normalize($0.name)) }
    }
    
    // MARK: Derivados
    
    /// Returns whether the form is editing an existing trip rather than creating a new one.
    var isEditing: Bool { tripID != nil }
    
    /// Inclusive number of travel days derived from ``startDate`` and ``endDate``.
    ///
    /// Normalizes both dates to the start of their calendar day so same-day trips, single-day
    /// trips, and trips crossing midnight compute accurate day counts (minimum `1`).
    var duration: Int {
        guard let startDate, let endDate else { return 1 }
        let calendar = Calendar.current
        let startDay = calendar.startOfDay(for: startDate)
        let endDay = calendar.startOfDay(for: endDate)
        let dayDiff = calendar.dateComponents([.day], from: startDay, to: endDay).day ?? 0
        return max(dayDiff + 1, 1)
    }
    
    /// Registered ``Luggage`` entities matching ``selectedLuggageIDs``.
    var selectedBags: [Luggage] {
        selectedLuggageIDs.compactMap { id in availableLuggage.first { $0.id == id } }
    }
    
    /// Keeps the first three bags in their original order as selection changes.
    var visibleLuggage: [Luggage] {
        Array(availableLuggage.prefix(3))
    }
    
    /// Fields that can prevent checklist generation, in form order.
    enum RequiredField: Hashable {
        case originState, destinationState, destinationCity, startDate, purpose, luggage
    }

    /// Keeps the form hints and the save guard in sync. A start date alone is a one-day trip.
    var missingFields: [RequiredField] {
        var missing: [RequiredField] = []
        if originUF == nil { missing.append(.originState) }
        if destinationUF == nil { missing.append(.destinationState) }
        if destination.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            missing.append(.destinationCity)
        }
        if startDate == nil { missing.append(.startDate) }
        if type == nil { missing.append(.purpose) }
        // An existing trip may be saved after its last bag is detached.
        if selectedBags.isEmpty && (!isEditing || !selectedLuggageIDs.isEmpty) {
            missing.append(.luggage)
        }
        return missing
    }

    var isValid: Bool { missingFields.isEmpty }

    /// Show actionable errors only after submission. The destination city picker
    /// becomes available once its state has been selected.
    var visibleValidationErrors: [RequiredField] {
        guard hasAttemptedGeneration else { return [] }
        return missingFields.filter { $0 != .destinationCity || destinationUF != nil }
    }
    
    /// Estimated luggage capacity assessment for the current duration, trip type, and bags.
    var assessment: LuggageAssessment? {
        guard startDate != nil, let type, !selectedBags.isEmpty else { return nil }
        return estimateLuggage.execute(days: duration, type: type, luggage: selectedBags)
    }
    
    // MARK: Bagagens
    
    /// Replaces ``selectedLuggageIDs`` with the subset of `ids` that exist in ``availableLuggage``.
    func setSelectedLuggageIDs(_ ids: [UUID]) {
        selectedLuggageIDs = ids.filter { id in availableLuggage.contains { $0.id == id } }
    }
    
    func toggleLuggageSelection(_ id: UUID) {
        guard availableLuggage.contains(where: { $0.id == id }) else { return }
        if let index = selectedLuggageIDs.firstIndex(of: id) {
            selectedLuggageIDs.remove(at: index)
        } else {
            selectedLuggageIDs.append(id)
        }
    }
    
    // MARK: Lembretes
    
    /// An unfinished reminder must be named or removed before another can be added.
    var canAddReminder: Bool {
        reminders.allSatisfy { !Self.sanitizeReminderName($0.title).isEmpty }
    }

    /// Appends a new reminder with an empty title and the default lead time.
    ///
    /// - Returns: The new identifier, or `nil` if a reminder still needs a name.
    @discardableResult
    func addReminder() -> UUID? {
        guard canAddReminder else { return nil }
        remindersEnabled = true
        let id = UUID()
        reminders.append(
            Reminder(
                id: id,
                date: .now,
                time: .now,
                title: "",
                reminderDescription: "",
                tripID: existing?.id ?? UUID(),
                offset: .oneDay
            )
        )
        updateReminderDate(id)
        return id
    }
    
    /// Removes the reminder matching `id` from ``reminders``.
    ///
    /// - Parameter id: Unique identifier of the reminder to remove.
    func removeReminder(_ id: UUID) { reminders.removeAll { $0.id == id } }
    
    /// Updates the title of an existing reminder while editing the form.
    ///
    /// - Parameters:
    ///   - id: Unique identifier of the reminder to update.
    ///   - name: New title typed by the user.
    func updateReminderName(id: UUID, name: String) {
        guard let index = reminders.firstIndex(where: { $0.id == id }) else { return }
        reminders[index].title = name
    }
    
    /// Sanitizes the title of an existing reminder when its text field finishes editing.
    ///
    /// - Parameter id: Unique identifier of the edited reminder.
    func commitReminderName(id: UUID) {
        guard let index = reminders.firstIndex(where: { $0.id == id }) else { return }
        reminders[index].title = Self.sanitizeReminderName(reminders[index].title)
    }
    
    /// Updates a reminder's alert lead time and recalculates its scheduled date and time.
    ///
    /// - Parameters:
    ///   - id: Unique identifier of the reminder.
    ///   - offset: Newly selected alert offset.
    func setReminderOffset(_ id: UUID, _ offset: TripReminderOffset) {
        guard let index = reminders.firstIndex(where: { $0.id == id }) else { return }
        reminders[index].offset = offset
        updateReminderDate(id)
    }
    
    /// Recalculates fire dates for all staged reminders after ``startDate`` changes.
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
        let dayStart = calendar.startOfDay(for: startDate)
        let eventDate = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: dayStart) ?? dayStart
        let fireDate = calendar.date(byAdding: .minute, value: -minutes, to: eventDate) ?? eventDate
        reminders[index].date = calendar.startOfDay(for: fireDate)
        reminders[index].time = calendar.date(from: calendar.dateComponents([.hour, .minute], from: fireDate)) ?? fireDate
    }
    
    // MARK: Salvar
    
    /// The checklist header can preview unsaved information without persisting it.
    var draftSummary: Trip? {
        guard var summary = existing else { return nil }
        summary.destination = destination
        summary.date = startDate ?? summary.date
        summary.duration = duration
        summary.type = type ?? summary.type
        return summary
    }

    /// Checklist-only changes must not rewrite unrelated reminders or trip fields.
    var hasPlanChanges: Bool {
        guard let previous = existing else { return true }
        return origin != previous.origin || destination != previous.destination
            || originUF != previous.ufOrigin || destinationUF != previous.ufDestination
            || type != previous.type || startDate != previous.date || endDate != previous.endDate
            || isRoundTrip != previous.isRoundTrip || repeatChoice != TripRepeatChoice(recurrence: previous.recurrence)
            || remindersEnabled != previous.remindersEnabled || reminders != previous.reminders
            || selectedLuggageIDs != previous.luggageIDs
    }

    /// Generates defaults once. Edits reconcile the active checklist only when its inputs change.
    /// - Returns: The persisted ``Trip`` on success, or `nil` when validation or persistence fails.
    func generateList(checklistEdits: ChecklistEdits? = nil) async -> Trip? {
        hasAttemptedGeneration = true
        guard isValid, let startDate, let type, let originUF, let destinationUF else { return nil }
        errorMessage = nil
        
        var trip = existing ?? Trip(
            name: "", date: startDate, ufPicture: destinationUF, type: type, duration: duration,
            recurrence: nil, ufOrigin: originUF, ufDestination: destinationUF, origin: "", destination: ""
        )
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
        refreshReminderDates()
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
        trip.remindersEnabled = remindersEnabled && !trip.reminders.isEmpty
        trip.recurrence = recurrence(for: repeatChoice, date: startDate)
        
        do {
            if let previous = existing {
                let needsReconciliation = previous.luggageIDs != trip.luggageIDs
                    || previous.duration != trip.duration
                    || previous.type != trip.type
                let saved = try await updateTrip.updateTrip(
                    trip, reconcilingChecklist: needsReconciliation, checklistEdits: checklistEdits
                )
                existing = saved
                return saved
            }
            try await createTrip.createTrip(trip)
            try await persistGeneratedChecklist(for: trip)
            return trip
        } catch {
            errorMessage = message(for: error)
            return nil
        }
    }

    /// Inserts suggestions only for a newly created trip.
    private func persistGeneratedChecklist(for trip: Trip) async throws {
        guard let createTripItem else { return }
        for generated in generateChecklist.execute(for: trip) {
            guard let luggageID = generated.luggageID ?? trip.luggageIDs.first else { continue }
            _ = try await createTripItem.execute(
                CreateItemRequest(
                    id: generated.id,
                    name: generated.name,
                    quantity: generated.quantity,
                    size: generated.unitLiters,
                    isEssencial: generated.isEssential,
                    isReturn: false,
                    isCustom: false,
                    catalogID: generated.catalogID,
                    luggageID: luggageID,
                    tripID: trip.id
                )
            )
        }
    }

    private func message(for error: any Error) -> String {
        if let tripError = error as? TripError, let description = tripError.errorDescription {
            return description
        }
        if error is ItemsUseCaseError {
            return "Não foi possível gerar os itens da lista. Tente novamente."
        }
        return "Não foi possível salvar a viagem. Tente novamente."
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
