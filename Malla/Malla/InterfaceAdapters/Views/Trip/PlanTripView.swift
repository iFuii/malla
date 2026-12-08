//
//  PlanTripView.swift
//  Malla
//
//  [NOVO] Tela "Planejar Viagem" (criar/editar) com o visual aprovado.
//  A View só desenha e repassa intenções ao `PlanTripViewModel`: validação, regras de checklist,
//  alerta de mala pequena e persistência vivem no ViewModel/Use Cases.
//

import SwiftUI

struct PlanTripView: View {
    private enum ReminderFocus: Hashable {
        case draft
        case existing(UUID)
    }

    @State private var viewModel: PlanTripViewModel
    @Environment(Coordinator.self) private var coordinator
    @State private var showingLuggagePicker = false
    @State private var isGenerating = false
    @FocusState private var focusedReminderField: ReminderFocus?
    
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
    }
    
    // MARK: Formulário
    
    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MallaTheme.sectionSpacing) {
                section("Para onde você vai?") {
                    RouteCardView(viewModel: viewModel)
                }
                section("Período") {
                    RangeCalendarView(start: Bindable(viewModel).startDate, end: Bindable(viewModel).endDate)
                    // [NOVO] Define se a viagem é só de ida ou de ida e volta (selo do card).
                    ToggleRow(title: "Ida e volta", isOn: Bindable(viewModel).isRoundTrip)
                }
                section("Motivo") { reasonPicker }
                section("Bagagem") {
                    bagSection
                    repeatRow
                }
                section("Lembretes (Opcional)") { reminderSection }
                if let error = viewModel.errorMessage {
                    Text(error).font(.jakarta(13)).foregroundStyle(MallaTheme.danger)
                }
            }
            .padding(.horizontal, MallaTheme.margin)
            .padding(.top, 8)
            .padding(.bottom, 20)
        }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: focusedReminderField) { oldValue, newValue in
            if oldValue == .draft && newValue != .draft {
                viewModel.commitReminderDraft()
            } else if case .existing(let id) = oldValue, newValue != oldValue {
                viewModel.commitReminderName(id: id)
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("OK") { focusedReminderField = nil }
                    .font(.jakarta(14, weight: .semibold))
                    .foregroundStyle(MallaTheme.primary)
            }
        }
        .safeAreaInset(edge: .bottom) {
            BottomBar {
                PrimaryButton(isGenerating ? "Gerando lista…" : "Gerar Lista",
                              isEnabled: viewModel.isValid && !isGenerating) {
                    Task {
                        isGenerating = true
                        defer { isGenerating = false }
                        guard let trip = await viewModel.generateList() else { return }
                        coordinator.showTripDetails(trip.id)
                    }
                }
            }
        }
        .sheet(isPresented: $showingLuggagePicker) {
            SelectLuggageSheet(luggage: viewModel.availableLuggage,
                               initialSelection: viewModel.selectedLuggageIDs) { ids in
                viewModel.setSelectedLuggageIDs(ids)
            }
                               .presentationDetents([.medium, .large])
                               .presentationDragIndicator(.visible)
        }
    }
    
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(title)
            content()
        }
    }
    
    // MARK: Origem e destino (estados empilhados)

    /// Dois blocos, UM EM CIMA DO OUTRO:
    ///
    ///     [SP]  cidade de origem
    ///     [MG]  cidade de destino
    ///
    /// [ALTERADO] O seletor experimental (`ufMenu`) ficava lado a lado. Agora cada linha tem o
    /// seletor de estado (Menu + Picker, como no experimento) seguido do campo de texto. Os
    /// textos "Ida"/"Volta" saíram daqui: o tipo da viagem agora é o toggle "Ida e volta" em
    /// "Período". O destino escolhido define a foto do card.
    private var routeCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            routeRow(title: "Origem", placeholder: "Ex. São Paulo",
                     city: Bindable(viewModel).origin,
                     uf: Bindable(viewModel).originUF)
            routeRow(title: "Destino", placeholder: "Ex. Belo Horizonte",
                     city: Bindable(viewModel).destination,
                     uf: Bindable(viewModel).destinationUF)
        }
        .padding(MallaTheme.margin)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: MallaTheme.cardRadius).fill(MallaTheme.primary))
    }

    /// [ViewThatFits] Em largura normal: `[UF] campo` numa linha.
    /// Em tela estreita / fonte grande: `[UF]` em cima e o campo embaixo.
    private func routeRow(title: String, placeholder: String, city: Binding<String>,
                          uf: Binding<UFModel?>) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .bottom, spacing: 12) {
                ufMenu(uf, title: title)
                cityField(title, placeholder, text: city)
            }
            VStack(alignment: .leading, spacing: 8) {
                ufMenu(uf, title: title)
                cityField(title, placeholder, text: city)
            }
        }
    }

    /// Seletor de estado: toque abre o menu com o Picker (lista dos 27 estados).
    private func ufMenu(_ selection: Binding<UFModel?>, title: String) -> some View {
        Menu {
            Picker("Estado", selection: selection) {
                Text("Nenhum").tag(UFModel?.none)

                ForEach(PlanTripViewModel.ufOptions) { uf in
                    Text("\(uf.abbreviation) · \(uf.rawValue)").tag(UFModel?.some(uf))
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(selection.wrappedValue?.abbreviation ?? "UF")
                    .font(.jakarta(14, weight: .semibold))
                    .foregroundStyle(selection.wrappedValue == nil ? Color.white.opacity(0.5) : Color.white)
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
        .accessibilityLabel("Estado de \(title.lowercased())")
        .accessibilityValue(selection.wrappedValue?.rawValue ?? "não escolhido")
    }

    private func cityField(_ title: String, _ placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.serif(14)).foregroundStyle(MallaTheme.sage)
            TextField("", text: text, prompt: Text(placeholder).foregroundColor(.white.opacity(0.5)))
                .font(.jakarta(15)).foregroundStyle(.white)
            Rectangle().fill(MallaTheme.sage.opacity(0.5)).frame(height: 1)
        }
        .frame(minWidth: 120, maxWidth: .infinity, alignment: .leading)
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
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }
    
    // MARK: Bagagem
    
    private var bagSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let assessment = viewModel.assessment, assessment.isInsufficient {
                VStack(alignment: .leading, spacing: 2) {
                    Label("A mala pode ser pequena demais para esta viagem.", systemImage: "exclamationmark.triangle.fill")
                        .font(.jakarta(11, weight: .semibold))
                    Text("Considere escolher uma mala maior para acomodar os itens necessários (estimativa: \(assessment.neededLiters)L, capacidade: \(assessment.capacityLiters)L).")
                        .font(.jakarta(10))
                }
                .foregroundStyle(MallaTheme.danger)
            }
            
            ForEach(viewModel.selectedBags) { bag in
                Button { showingLuggagePicker = true } label: {
                    HStack(spacing: 10) {
                        Image(bag.liters.imageName).resizable().scaledToFit().frame(width: 28, height: 28)
                        Text(bag.name).font(.jakarta(14)).foregroundStyle(MallaTheme.primary).lineLimit(1)
                        Spacer(minLength: 8)
                        Text("\(bag.liters.sizeCode) • \(bag.liters.rawValue)")
                            .font(.jakarta(11)).foregroundStyle(MallaTheme.textSecondary).lineLimit(1)
                    }
                    .padding(.horizontal, MallaTheme.margin).frame(minHeight: MallaTheme.rowHeight)
                    .background(Capsule().fill(MallaTheme.card)).contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            AddRow(title: "Adicionar Bagagem") { showingLuggagePicker = true }
            AddRow(title: "Criar Bagagem") { coordinator.presentSheet(.createBag) }
        }
    }
    
    private var repeatRow: some View {
        AdaptiveStack(spacing: 4) {
            Text("Repetir viagem (Opcional)").font(.jakarta(14)).foregroundStyle(MallaTheme.primary)
            Picker("Repetir viagem (Opcional)", selection: Bindable(viewModel).repeatChoice) {
                ForEach(TripRepeatChoice.allCases) { Text($0.rawValue).tag($0) }
            }
            .tint(.gray)
        }
        .padding(.horizontal, MallaTheme.margin).frame(minHeight: MallaTheme.rowHeight)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Capsule().fill(MallaTheme.card))
    }
    
    // MARK: Lembretes
    
    private var reminderSection: some View {
        VStack(spacing: 0) {
            ForEach(viewModel.reminders) { reminder in
                reminderRow(reminder)
                Divider().padding(.leading, 34)
            }
            addReminderRow
        }
        .padding(.horizontal, 10)
    }

    @ViewBuilder
    private var addReminderRow: some View {
        if viewModel.isAddingReminder {
            reminderInputRow(
                name: Bindable(viewModel).draftReminderName,
                offset: Bindable(viewModel).draftReminderOffset,
                label: "Lembrete",
                prompt: "Nome do lembrete",
                focusValue: .draft,
                onSubmit: {
                    focusedReminderField = nil
                    viewModel.commitReminderDraft()
                },
                onRemove: {
                    viewModel.cancelAddingReminder()
                    if focusedReminderField == .draft { focusedReminderField = nil }
                },
                removeAccessibilityLabel: "Cancelar novo lembrete"
            )
            .onAppear { focusedReminderField = .draft }
        } else {
            Button {
                focusedReminderField = nil
                viewModel.startAddingReminder()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(MallaTheme.add)
                    Text("Adicionar lembrete")
                        .font(.jakarta(14))
                        .foregroundStyle(MallaTheme.primary)
                    Spacer()
                }
                .frame(minHeight: MallaTheme.rowHeight)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Adicionar lembrete")
        }
    }

    private func reminderRow(_ reminder: Reminder) -> some View {
        reminderInputRow(
            name: Binding(
                get: { reminder.title },
                set: { viewModel.updateReminderName(id: reminder.id, name: $0) }
            ),
            offset: Binding(
                get: { reminder.offset ?? TripReminderOffset.none },
                set: { viewModel.setReminderOffset(reminder.id, $0) }
            ),
            label: "Lembrete",
            prompt: "Nome do lembrete",
            focusValue: .existing(reminder.id),
            onSubmit: {
                viewModel.commitReminderName(id: reminder.id)
                focusedReminderField = nil
            },
            onRemove: {
                if focusedReminderField == .existing(reminder.id) { focusedReminderField = nil }
                viewModel.removeReminder(reminder.id)
            },
            removeAccessibilityLabel: reminder.title.isEmpty ? "Remover lembrete" : "Remover \(reminder.title)"
        )
    }

    private func reminderInputRow(
        name: Binding<String>,
        offset: Binding<TripReminderOffset>,
        label: String,
        prompt: String,
        focusValue: ReminderFocus,
        onSubmit: @escaping () -> Void,
        onRemove: @escaping () -> Void,
        removeAccessibilityLabel: String
    ) -> some View {
        HStack(spacing: 12) {
            Button(action: onRemove) {
                Image(systemName: "minus.circle.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(MallaTheme.remove)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(removeAccessibilityLabel)

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.jakarta(11))
                    .foregroundStyle(MallaTheme.textSecondary)
                TextField(
                    "",
                    text: name,
                    prompt: Text(prompt)
                        .foregroundColor(MallaTheme.textSecondary.opacity(0.7))
                )
                .font(.jakarta(14))
                .foregroundStyle(MallaTheme.primary)
                .textInputAutocapitalization(.sentences)
                .submitLabel(.done)
                .focused($focusedReminderField, equals: focusValue)
                .onSubmit(onSubmit)
                .accessibilityLabel(label)
                .accessibilityValue(name.wrappedValue.isEmpty ? "vazio" : name.wrappedValue)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Menu {
                Picker("Alerta", selection: offset) {
                    ForEach(TripReminderOffset.allCases) { Text($0.rawValue).tag($0) }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(offset.wrappedValue.rawValue)
                        .font(.jakarta(12))
                        .lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                }
                .foregroundStyle(MallaTheme.textSecondary)
                .frame(minHeight: 44, alignment: .trailing)
                .contentShape(Rectangle())
            }
            .accessibilityLabel("Antecedência do lembrete")
            .accessibilityValue(offset.wrappedValue.rawValue)
        }
        .frame(minHeight: MallaTheme.rowHeight)
    }
}

// MARK: - RouteCardView

private struct RouteCardView: View {
    @Bindable var viewModel: PlanTripViewModel
    @State private var activeSheet: RouteSheet?
    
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
                        isLoading: viewModel.isLoadingOriginCities,
                        errorMessage: viewModel.originCitiesError,
                        filter: viewModel.filteredOriginCities(query:)
                    )
                    
                case .destinationCity:
                    CityPickerSheet(
                        title: "Cidade de Destino",
                        uf: viewModel.destinationUF,
                        selectedCity: $viewModel.destination,
                        isLoading: viewModel.isLoadingDestinationCities,
                        errorMessage: viewModel.destinationCitiesError,
                        filter: viewModel.filteredDestinationCities(query:)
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
                    .foregroundStyle(selectedUF == nil ? Color.white.opacity(0.5) : Color.white)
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

private struct UFPickerSheet: View {
    let title: String
    let selectedUF: UFModel?
    let onSelect: (UFModel) -> Void
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(title)
                    .font(.jakarta(17, weight: .bold))
                    .foregroundStyle(MallaTheme.primary)
                Spacer()
                Button("Fechar") { dismiss() }
                    .font(.jakarta(15, weight: .medium))
                    .foregroundStyle(MallaTheme.primary)
            }
            .padding(.horizontal, MallaTheme.margin)
            .padding(.top, 16)
            .padding(.bottom, 12)
            
            Divider()
            
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(PlanTripViewModel.ufOptions) { uf in
                        Button {
                            onSelect(uf)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Text(uf.abbreviation)
                                    .font(.jakarta(14, weight: .bold))
                                    .foregroundStyle(MallaTheme.primary)
                                    .frame(width: 32, alignment: .leading)
                                
                                Text(uf.rawValue)
                                    .font(.jakarta(15))
                                    .foregroundStyle(MallaTheme.primary)
                                
                                Spacer()
                                
                                if selectedUF == uf {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(MallaTheme.primary)
                                }
                            }
                            .padding(.horizontal, MallaTheme.margin)
                            .frame(minHeight: 46)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        
                        Divider()
                            .padding(.leading, MallaTheme.margin)
                    }
                }
            }
        }
        .background(MallaTheme.background.ignoresSafeArea())
        .presentationBackground(MallaTheme.background)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
