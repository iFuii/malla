//
//  PlanTripView.swift
//  Malla
//
//  [NOVO] Tela "Planejar Viagem" (criar/editar) com o visual aprovado.
//  A View só desenha e repassa intenções ao `PlanTripViewModel`: validação, regras de checklist,
//  alerta de mala pequena e persistência vivem no ViewModel/Use Cases.
//

import SwiftUI
#if DEBUG
import SwiftData
#endif

private enum TripFormSection: Hashable {
    case route, period, purpose, luggage
}

private extension PlanTripViewModel.RequiredField {
    var section: TripFormSection {
        switch self {
        case .originState, .destinationState, .destinationCity: .route
        case .startDate: .period
        case .purpose: .purpose
        case .luggage: .luggage
        }
    }

    func prompt(hasLuggage: Bool) -> LocalizedStringKey {
        switch self {
        case .originState: "Selecione o estado de origem."
        case .destinationState: "Selecione o estado de destino."
        case .destinationCity: "Informe a cidade de destino."
        case .startDate: "Selecione a data de início da viagem."
        case .purpose: "Escolha o motivo da viagem."
        case .luggage: hasLuggage ? "Selecione pelo menos uma bagagem." : "Crie uma bagagem para esta viagem."
        }
    }
}

/// Trip creation and editing form backed by ``PlanTripViewModel``.
///
/// Renders route selection, date range, trip purpose, luggage assignment, reminders, and
/// recurrence while delegating all validation and persistence logic to the view model.
struct PlanTripView: View {
    private static let addReminderAnchorID = "addReminderAnchor"

    @State private var viewModel: PlanTripViewModel
    @State private var showingAllLuggage = false
    @Environment(Coordinator.self) private var coordinator
    @Environment(\.colorScheme) private var colorScheme
    @State private var isGenerating = false
    @State private var pendingFocusReminderID: UUID?
    @FocusState private var focusedReminderID: UUID?
    
    /// Creates the trip planning screen.
    ///
    /// - Parameter viewModel: View model managing form state and persistence.
    init(viewModel: PlanTripViewModel) { _viewModel = State(initialValue: viewModel) }
    
    var body: some View {
        Group {
            switch viewModel.state {
                case .loading:
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                case .notFound:
                    ContentUnavailableView("Viagem não encontrada", systemImage: "airplane",
                                           description: Text("Volte à lista e tente abrir a viagem novamente."))
                case .ready:
                    form
            }
        }
        .background(MallaTheme.background.ignoresSafeArea())
        .appNavigationTitle(viewModel.isEditing ? "Editar Viagem" : "Planejar Viagem")
        .toolbar(.hidden, for: .tabBar)
        .task { await viewModel.load() }
        .onChange(of: coordinator.sheet) { oldValue, newValue in
            if oldValue == .createBag && newValue == nil { Task { await viewModel.loadLuggage() } }
        }
        .onChange(of: viewModel.startDate) { _, _ in viewModel.refreshReminderDates() }
        .sheet(isPresented: $showingAllLuggage) {
            SelectLuggageSheet(
                luggage: viewModel.availableLuggage,
                initialSelection: viewModel.selectedLuggageIDs
            ) { ids in
                viewModel.setSelectedLuggageIDs(ids)
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }
    
    // MARK: Formulário
    
    private var form: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: MallaTheme.sectionSpacing) {
                    section("Para onde você vai?", .route) {
                        RouteCardView(viewModel: viewModel)
                        validationMessages(for: .route)
                    }
                    section("Período", .period) {
                        RangeCalendarView(start: Bindable(viewModel).startDate, end: Bindable(viewModel).endDate)
                        validationMessages(for: .period)
                        ToggleRow(title: "Ida e volta", isOn: Bindable(viewModel).isRoundTrip, tint: MallaTheme.greenAny)
                        repeatRow
                    }
                    section("Motivo", .purpose) {
                        reasonPicker
                        validationMessages(for: .purpose)
                    }
                    section("Bagagem", .luggage) {
                        bagSection
                        validationMessages(for: .luggage)
                    }
                    reminderSection
                    if let error = viewModel.errorMessage {
                        Text(error).font(.jakarta(13)).foregroundStyle(MallaTheme.warningText(for: colorScheme))
                    }
                }
                .padding(.horizontal, MallaTheme.margin)
                .padding(.top, 8)
                .padding(.bottom, 56)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: focusedReminderID) { oldValue, newValue in
                if let oldValue, oldValue != newValue {
                    viewModel.commitReminderName(id: oldValue)
                }
                guard let newValue else { return }
                let isLastReminder = newValue == viewModel.reminders.last?.id
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(150))
                    guard focusedReminderID == newValue else { return }
                    withAnimation(.easeInOut(duration: 0.25)) {
                        if isLastReminder {
                            proxy.scrollTo(Self.addReminderAnchorID, anchor: .bottom)
                        } else {
                            proxy.scrollTo(newValue, anchor: .center)
                        }
                    }
                }
            }
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("OK") { focusedReminderID = nil }
                        .font(.jakarta(14, weight: .semibold))
                        .foregroundStyle(MallaTheme.titleNormal)
                }
            }
            .safeAreaInset(edge: .bottom) {
                BottomBar {
                    PrimaryButton(isGenerating ? "Gerando lista…" : "Gerar Lista",
                                  isEnabled: !isGenerating) {
                        submit(using: proxy)
                    }
                }
            }
           
        }
    }
    
    private func section<Content: View>(
        _ title: String, _ section: TripFormSection,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(title)
            content()
        }
        .id(section)
    }

    private func validationMessages(for section: TripFormSection) -> some View {
        ForEach(viewModel.visibleValidationErrors.filter { $0.section == section }, id: \.self) { field in
            Label(field.prompt(hasLuggage: !viewModel.availableLuggage.isEmpty), systemImage: "exclamationmark.circle")
                .font(.jakarta(12))
                .foregroundStyle(MallaTheme.warningText(for: colorScheme))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// Scroll only on submission so resolving an error never moves the form to the next one.
    private func submit(using proxy: ScrollViewProxy) {
        guard !isGenerating else { return }
        focusedReminderID = nil
        isGenerating = true
        Task {
            defer { isGenerating = false }
            if let trip = await viewModel.generateList() {
                coordinator.showTripDetails(trip.id)
            } else if let first = viewModel.visibleValidationErrors.first {
                withAnimation(.easeInOut(duration: 0.25)) {
                    proxy.scrollTo(first.section, anchor: .top)
                }
            }
        }
    }
    
    // MARK: Motivo
    
    private var reasonPicker: some View {
        AdaptiveStack(spacing: MallaTheme.margin) {
            ForEach(TripType.allCases) { reason in
                let isOn = viewModel.type == reason
                Button { viewModel.type = reason } label: {
                    Text(reason.rawValue).font(.jakarta(14, weight: isOn ? .bold : .medium))
                        .foregroundStyle(isOn ? Color.white : MallaTheme.primary)
                        .frame(maxWidth: .infinity).frame(minHeight: 44)
                        .background(Capsule().fill(isOn ? MallaTheme.primary : MallaTheme.tertiary))
                        .overlay {
                            if isOn {
                                Capsule()
                                    .stroke(MallaTheme.secondary, lineWidth: 1.5)
                                    .padding(-3)
                                    .allowsHitTesting(false)
                            }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }
    
    // MARK: Bagagem
    
    private var bagSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            if viewModel.availableLuggage.isEmpty {
                Text("Você ainda não tem uma bagagem cadastrada. Crie uma para usar nesta viagem.")
                    .font(.jakarta(13))
                    .foregroundStyle(MallaTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                AddRow(title: "Criar bagagem") {
                    coordinator.presentSheet(.createBag)
                }
            } else {
                Text("Selecione as bagagens que você vai levar nesta viagem.")
                    .font(.jakarta(13))
                    .foregroundStyle(MallaTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                luggageCard
                if let selectedCountText = selectedLuggageCountText {
                    Text(selectedCountText)
                        .font(.jakarta(13, weight: .semibold))
                        .foregroundStyle(MallaTheme.TitleGreen)
                }
                if let assessment = viewModel.assessment, assessment.isInsufficient {
                    VStack(alignment: .leading, spacing: 2) {
                        Label("A mala pode ser pequena demais para esta viagem.", systemImage: "exclamationmark.triangle.fill")
                            .font(.jakarta(11, weight: .semibold))
                        Text("Considere escolher uma mala maior para acomodar os itens necessários (estimativa: \(assessment.neededLiters)L, capacidade: \(assessment.capacityLiters)L).")
                            .font(.jakarta(10))
                    }
                    .foregroundStyle(MallaTheme.danger)
                }
                AddRow(title: "Criar nova bagagem") {
                    coordinator.presentSheet(.createBag)
                }
            }
        }
    }
    
    /// Count of bags already marked for this trip. Hidden while none are selected.
    private var selectedLuggageCountText: String? {
        let count = viewModel.selectedLuggageIDs.count
        guard count > 0 else { return nil }
        return count == 1 ? "1 bagagem selecionada" : "\(count) bagagens selecionadas"
    }

    /// One card holding the visible bags, with dividers between rows and the see-more action.
    private var luggageCard: some View {
        VStack(spacing: 0) {
            ForEach(Array(viewModel.visibleLuggage.enumerated()), id: \.element.id) { index, bag in
                luggageChoice(bag)
                if index < viewModel.visibleLuggage.count - 1 || viewModel.availableLuggage.count > 3 {
                    Divider().padding(.horizontal, MallaTheme.margin)
                }
            }
            if viewModel.availableLuggage.count > 3 {
                Button {
                    showingAllLuggage = true
                } label: {
                    Text("Ver mais bagagens")
                        .font(.jakarta(14, weight: .semibold))
                        .foregroundStyle(MallaTheme.TitleGreen)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .padding(.horizontal, MallaTheme.margin)
                }
                .buttonStyle(.plain)
            }
        }
        .background(RoundedRectangle(cornerRadius: MallaTheme.cardRadius).fill(MallaTheme.card))
    }

    private func luggageChoice(_ bag: Luggage) -> some View {
        let selected = viewModel.selectedLuggageIDs.contains(bag.id)
        return Button {
            viewModel.toggleLuggageSelection(bag.id)
        } label: {
            HStack(spacing: 10) {
                Image(bag.liters.imageName).resizable().scaledToFit().frame(width: 28, height: 28)
                Text(bag.name).font(.jakarta(14)).foregroundStyle(MallaTheme.TitleGreen).lineLimit(1)
                Spacer(minLength: 8)
                Text("\(bag.liters.sizeCode) • \(bag.liters.rawValue)")
                    .font(.jakarta(11)).foregroundStyle(MallaTheme.TitleGreen).lineLimit(1)
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 18))
                    .foregroundStyle(selected ? MallaTheme.TitleGreen : MallaTheme.textSecondary)
            }
            .padding(.horizontal, MallaTheme.margin).frame(minHeight: MallaTheme.rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(bag.name)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
    
    private var repeatRow: some View {
        HStack(spacing: 8) {
            Text("Repetir Viagem")
                .font(.jakarta(14))
                .foregroundStyle(MallaTheme.titleNormal)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Spacer(minLength: 8)
            Picker("Repetir Viagem", selection: Bindable(viewModel).repeatChoice) {
                ForEach(TripRepeatChoice.allCases) { Text($0.rawValue).tag($0) }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .tint(.secondary)
            .fixedSize()
            .accessibilityLabel("Repetir Viagem")
        }
        .padding(.horizontal, MallaTheme.margin).frame(minHeight: MallaTheme.rowHeight)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Capsule().fill(MallaTheme.card))
    }
    
    // MARK: Lembretes
    
    private var reminderSection: some View {
        VStack(alignment: .leading, spacing: MallaTheme.itemSpacing) {
            Toggle(isOn: Bindable(viewModel).remindersEnabled) {
                Text("Lembretes")
                    .font(.serif(20))
                    .foregroundStyle(MallaTheme.titleNormal)
            }
            .tint(MallaTheme.greenAny)
            .onChange(of: viewModel.remindersEnabled) { _, enabled in
                if !enabled {
                    pendingFocusReminderID = nil
                    focusedReminderID = nil
                }
            }

            if viewModel.remindersEnabled {
                let canAddReminder = viewModel.canAddReminder
                ForEach(viewModel.reminders) { reminder in
                    reminderRow(reminder)
                        .id(reminder.id)
                }
                if !canAddReminder {
                    Label("Dê um nome ao lembrete para adicionar outro.", systemImage: "info.circle")
                        .font(.jakarta(13))
                        .foregroundStyle(MallaTheme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                AddRow(title: "Adicionar lembrete") {
                    pendingFocusReminderID = viewModel.addReminder()
                }
                .disabled(!canAddReminder)
                .opacity(canAddReminder ? 1 : 0.5)
                .id(Self.addReminderAnchorID)
            }
        }
    }

    private func reminderRow(_ reminder: Reminder) -> some View {
        HStack(spacing: 12) {
            Button {
                if focusedReminderID == reminder.id { focusedReminderID = nil }
                if pendingFocusReminderID == reminder.id { pendingFocusReminderID = nil }
                viewModel.removeReminder(reminder.id)
            } label: {
                Image(systemName: "minus.circle.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(MallaTheme.remove)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(reminder.title.isEmpty ? "Remover lembrete" : "Remover \(reminder.title)")

            TextField(
                "",
                text: Binding(
                    get: { reminder.title },
                    set: { viewModel.updateReminderName(id: reminder.id, name: $0) }
                ),
                prompt: Text("Nome do lembrete")
                    .foregroundColor(MallaTheme.tertiaryText.opacity(0.7))
            )
            .font(.jakarta(14))
            .foregroundStyle(MallaTheme.tertiaryText)
            .textInputAutocapitalization(.sentences)
            .submitLabel(.done)
            .focused($focusedReminderID, equals: reminder.id)
            .onSubmit {
                viewModel.commitReminderName(id: reminder.id)
                focusedReminderID = nil
            }
            .onAppear {
                if pendingFocusReminderID == reminder.id {
                    focusedReminderID = reminder.id
                    pendingFocusReminderID = nil
                }
            }
            .accessibilityLabel("Nome do lembrete")
            .accessibilityValue(reminder.title.isEmpty ? "vazio" : reminder.title)

            if focusedReminderID == reminder.id {
                reminderOffsetMenu(reminder)
            }
        }
        .padding(.horizontal, MallaTheme.margin)
        .frame(minHeight: MallaTheme.rowHeight)
        .background(Capsule().fill(MallaTheme.card))
    }

    /// Keep the full title visible until the user starts editing a reminder.
    private func reminderOffsetMenu(_ reminder: Reminder) -> some View {
        Menu {
            Picker("Alerta", selection: Binding(
                get: { reminder.offset ?? TripReminderOffset.none },
                set: { viewModel.setReminderOffset(reminder.id, $0) }
            )) {
                ForEach(TripReminderOffset.allCases) { Text($0.rawValue).tag($0) }
            }
        } label: {
            HStack(spacing: 4) {
                Text((reminder.offset ?? TripReminderOffset.none).rawValue)
                    .font(.jakarta(12))
                    .lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 10, weight: .semibold))
            }
            .foregroundStyle(MallaTheme.tertiaryText)
            .frame(minHeight: 44, alignment: .trailing)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("Antecedência do lembrete")
        .accessibilityValue((reminder.offset ?? TripReminderOffset.none).rawValue)
    }
}

// MARK: - RouteCardView

/// Card displaying origin and destination state/city selectors with sheet triggers.
private struct RouteCardView: View {
    @Bindable var viewModel: PlanTripViewModel
    @State private var activeSheet: RouteSheet?
    
    /// Identifies which state or city picker sheet is currently presented.
    private enum RouteSheet: Identifiable {
        case originUF
        case destinationUF
        case originCity
        case destinationCity
        
        var id: Self { self }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            routeRow(
                title: "Origem",
                placeholder: viewModel.originUF == nil ? "Selecione a UF" : "Selecionar cidade",
                selectedCity: viewModel.origin,
                selectedUF: viewModel.originUF,
                isLoading: viewModel.isLoadingOriginCities,
                way: .goWay,
                onTapUF: { activeSheet = .originUF },
                onTapCity: { activeSheet = .originCity }
            )
            
            routeRow(
                title: "Destino",
                placeholder: viewModel.destinationUF == nil ? "Selecione a UF" : "Selecionar cidade",
                selectedCity: viewModel.destination,
                selectedUF: viewModel.destinationUF,
                isLoading: viewModel.isLoadingDestinationCities,
                way: .returnWay,
                onTapUF: { activeSheet = .destinationUF },
                onTapCity: { activeSheet = .destinationCity }
            )
        }
        .padding(MallaTheme.margin)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: MallaTheme.cardRadius).fill(MallaTheme.primary))
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
                case .originUF:
                    UFPickerSheet(
                        title: "Estado de Origem",
                        selectedUF: viewModel.originUF
                    ) { newUF in
                        Task { await viewModel.updateOriginUF(newUF) }
                    }
                    
                case .destinationUF:
                    UFPickerSheet(
                        title: "Estado de Destino",
                        selectedUF: viewModel.destinationUF
                    ) { newUF in
                        Task { await viewModel.updateDestinationUF(newUF) }
                    }
                    
                case .originCity:
                    CityPickerSheet(
                        title: "Cidade de Origem",
                        uf: viewModel.originUF,
                        selectedCity: $viewModel.origin,
                        viewModel: viewModel.makeOriginCitySearchViewModel()
                    )
                    
                case .destinationCity:
                    CityPickerSheet(
                        title: "Cidade de Destino",
                        uf: viewModel.destinationUF,
                        selectedCity: $viewModel.destination,
                        viewModel: viewModel.makeDestinationCitySearchViewModel()
                    )
            }
        }
    }
    
    private func routeRow(
        title: String,
        placeholder: String,
        selectedCity: String,
        selectedUF: UFModel?,
        isLoading: Bool,
        way: WayTypeModel,
        onTapUF: @escaping () -> Void,
        onTapCity: @escaping () -> Void
    ) -> some View {
        let isCityEnabled = selectedUF != nil
        return HStack(alignment: .bottom, spacing: 12) {
            ufButton(selectedUF: selectedUF, title: title, action: onTapUF)
            cityField(
                title,
                placeholder,
                selectedCity: selectedCity,
                isLoading: isLoading,
                isEnabled: isCityEnabled,
                action: onTapCity
            )
            wayTag(way)
        }
    }
    
    private func ufButton(
        selectedUF: UFModel?,
        title: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(selectedUF?.abbreviation ?? "UF")
                    .font(.jakarta(14, weight: .semibold))
                    .foregroundStyle(selectedUF == nil ? MallaTheme.tertiary.opacity(0.9) : MallaTheme.tertiary)
                    .lineLimit(1)
                
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(MallaTheme.tertiary)
            }
            .padding(.horizontal, 10)
            .frame(minWidth: 56, minHeight: 44)
            .background(RoundedRectangle(cornerRadius: MallaTheme.fieldRadius).fill(Color.white.opacity(0.12)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Estado de \(title.lowercased())")
        .accessibilityValue(selectedUF?.rawValue ?? "não escolhido")
    }
    
    private func cityField(
        _ title: String,
        _ placeholder: String,
        selectedCity: String,
        isLoading: Bool,
        isEnabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.serif(14)).foregroundStyle(MallaTheme.sage)
                HStack(spacing: 6) {
                    Text(selectedCity.isEmpty ? placeholder : selectedCity)
                        .font(.jakarta(15))
                        .foregroundStyle(selectedCity.isEmpty ? Color.white.opacity(0.5) : Color.white)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    if isLoading {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(0.75)
                    } else if isEnabled {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(MallaTheme.sage)
                    }
                }
                Rectangle().fill(MallaTheme.sage.opacity(0.5)).frame(height: 1)
            }
            .frame(minWidth: 120, maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
    
    private func wayTag(_ way: WayTypeModel) -> some View {
        Text(way.rawValue)
            .font(.jakarta(12))
            .foregroundStyle(MallaTheme.sage)
            .lineLimit(1)
            .padding(.bottom, 4)
            .accessibilityLabel("Trecho de \(way.rawValue.lowercased())")
    }
}

// MARK: - UFPickerSheet

/// Modal sheet allowing the user to search and pick a Brazilian federative unit (UF).
///
/// Conforms to Apple Human Interface Guidelines for searchable sheets by using a native
/// `NavigationStack`, semantic `.cancellationAction` toolbar placement, an initially unfocused
/// system `.searchable` bar, resizable detents, and `ContentUnavailableView` states.
private struct UFPickerSheet: View {
    let title: String
    let selectedUF: UFModel?
    let onSelect: (UFModel) -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var selectedDetent: PresentationDetent = .large
    @State private var searchQuery = ""
    
    private var trimmedQuery: String {
        searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private var filteredUFs: [UFModel] {
        guard !trimmedQuery.isEmpty else {
            return PlanTripViewModel.ufOptions
        }
        
        let normalizedQuery = Self.normalize(trimmedQuery)
        return PlanTripViewModel.ufOptions.filter { uf in
            Self.normalize(uf.rawValue).contains(normalizedQuery)
            || Self.normalize(uf.abbreviation).contains(normalizedQuery)
        }
    }
    
    var body: some View {
        NavigationStack {
            resultsContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(MallaTheme.background)
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar", role: .cancel) {
                            dismiss()
                        }
                    }
                }
                .searchable(
                    text: $searchQuery,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Buscar estado..."
                )
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled(true)
                .transaction { $0.animation = nil }
        }
        .tint(MallaTheme.titleNormal)
        .presentationBackground(MallaTheme.background)
        .presentationDetents([.medium, .large], selection: $selectedDetent)
        .presentationDragIndicator(.visible)
        .presentationContentInteraction(.scrolls)
    }
    
    @ViewBuilder
    private var resultsContent: some View {
        if filteredUFs.isEmpty {
            ContentUnavailableView.search(text: trimmedQuery)
        } else {
            ufList
        }
    }
    
    private var ufList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(filteredUFs) { uf in
                    ufRow(for: uf)
                    
                    Divider()
                        .padding(.leading, MallaTheme.margin)
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }
    
    private func ufRow(for uf: UFModel) -> some View {
        let isSelected = selectedUF == uf
        
        return Button {
            onSelect(uf)
            dismiss()
        } label: {
            HStack(spacing: 12) {
                Text(verbatim: uf.abbreviation)
                    .font(.jakarta(14, weight: .bold))
                    .foregroundStyle(MallaTheme.titleNormal)
                    .frame(width: 32, alignment: .leading)
                
                Text(verbatim: uf.rawValue)
                    .font(.jakarta(15))
                    .foregroundStyle(MallaTheme.titleNormal.opacity(0.6))
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(MallaTheme.titleNormal)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, MallaTheme.margin)
            .frame(minHeight: 46)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
    
    private static func normalize(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pt_BR"))
    }
}

#if DEBUG
#Preview("Planejar viagem • Validação") {
    @Previewable @State var coordinator = Coordinator()
    @Previewable @State var container = try? ModelContainer(
        for: TripModel.self, TripItemModel.self, TripLuggageModel.self, LuggageModel.self, ReminderModel.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )

    if let container {
        let factory = AppViewFactory(dependencies: .live(modelContainer: container))
        NavigationStack(path: $coordinator.tripPath) {
            PlanTripView(viewModel: factory.makePlanTripViewModel(tripID: nil))
                .navigationDestination(for: AppRoute.self) { factory.makeView(for: $0) }
        }
        .sheet(item: $coordinator.sheet) { route in
            NavigationStack { factory.makeSheetView(for: route) }
        }
        .environment(coordinator)
    } else {
        Text("Não foi possível preparar a prévia da viagem.")
    }
}
#endif
