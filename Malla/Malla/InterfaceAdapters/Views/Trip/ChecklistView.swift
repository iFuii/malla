//
//  ChecklistView.swift
//  Malla
//

import SwiftUI


/// A partially typed item belongs to the shared editing session, even before Return.
struct ChecklistItemDraft {
    var essential: Bool?
    var name = ""
    var quantity = 1

    @MainActor
    mutating func commit(to model: ChecklistViewModel) -> Bool {
        guard let essential else { return true }
        if !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            guard model.stageItem(name: name, essential: essential, quantity: quantity) else { return false }
        }
        self = ChecklistItemDraft()
        return true
    }
}

/// Displays the selected bag and delegates confirmation of both tabs to TripDetailView.
struct ChecklistView: View {
    @Bindable var viewModel: ChecklistViewModel
    let draftSummary: Trip?
    @Environment(Coordinator.self) private var coordinator
    private var isEditing: Bool { viewModel.isEditing }
    @State private var essentialsExpanded = true
    @State private var showingLuggagePicker = false
    @State private var pendingBagSelection: [UUID]?
    @State private var bagToRemove: Luggage?
    @State private var showingChecklistCompletion = false
    @State private var showingChecklistReset = false
    @State private var checkmarkFrames: [UUID: CGRect] = [:]
    @State private var dragVisited: Set<UUID> = []
    @Binding var draft: ChecklistItemDraft
    /// Requests the parent view to start the shared editing session.
    let onBeginEditing: () -> Void
    @FocusState private var draftFocused: Bool
    
    var body: some View {
        Group {
            switch viewModel.state {
            case .loading:
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            case .notFound:
                ContentUnavailableView("Viagem não encontrada", systemImage: "airplane",
                                       description: Text("Volte à lista e tente abrir a viagem novamente."))
            case .ready:
                if let trip = viewModel.trip { content(trip) }
            }
        }
    }
    
    // MARK: Conteúdo
    
    private var checklistActions: some View {
        VStack(spacing: MallaTheme.itemSpacing) {
            if viewModel.isChecklistCompleted {
                Label("Lista concluída", systemImage: "checkmark.circle.fill")
                    .font(.jakarta(16, weight: .semibold))
                    .foregroundStyle(MallaTheme.TitleGreen)
                    .frame(maxWidth: .infinity)
            } else {
                PrimaryButton("Concluir Lista", isWide: true) {
                    showingChecklistCompletion = true
                }
            }

            if viewModel.canResetChecklist {
                PrimaryButton("Reiniciar lista", style: .secondary, isWide: true,
                              titleColor: MallaTheme.titleNormal) {
                    showingChecklistReset = true
                }
            }
        }
    }

    /// Displays guidance when the trip has no associated luggage.
    private var emptyLuggageState: some View {
        VStack(spacing: MallaTheme.itemSpacing) {
            EmptyStateView(
                systemName: "suitcase.rolling",
                title: "Nenhuma bagagem nesta viagem",
                message: "Adicione uma bagagem para começar a organizar seu checklist."
            )

            PrimaryButton("Adicionar bagagem", isWide: true) {
                addLuggage()
            }
        }
    }
    
    private func content(_ trip: Trip) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MallaTheme.sectionSpacing) {
                VStack(alignment: .leading, spacing: MallaTheme.itemSpacing) {
                    summaryCard(draftSummary ?? trip)
                    if viewModel.hasBags, let warning = viewModel.fullLuggageWarning {
                        LuggageFullWarningBanner(warning: warning)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
                .animation(.snappy, value: viewModel.fullLuggageWarning)
                if viewModel.hasBags {
                    BagChips(
                        bags: viewModel.bags,
                        selected: bagSelection,
                        onAdd: isEditing ? { openBagPicker() } : nil,
                        onRemove: isEditing && viewModel.canRemoveBag ? { bagToRemove = $0 } : nil
                    )

                    itemSections
                } else if viewModel.errorMessage == nil {
                    emptyLuggageState
                }
                
                if let error = viewModel.errorMessage {
                    Text(error).font(.jakarta(13)).foregroundStyle(MallaTheme.danger)
                }
                if viewModel.hasBags && !isEditing && !viewModel.isReturnCompleted {
                    checklistActions
                }
            }
            .padding(.horizontal, MallaTheme.margin).padding(.top, 8).padding(.bottom, 20)
            .coordinateSpace(.named("checklist"))
        }
        .scrollDismissesKeyboard(.interactively)
        .onPreferenceChange(ChecklistFramePreferenceKey.self) { checkmarkFrames = $0 }
        .onChange(of: isEditing) { _, editing in
            if editing { essentialsExpanded = true }
        }
        .disabled(viewModel.isSavingChecklist)
        .sheet(isPresented: $showingLuggagePicker, onDismiss: {
            guard let ids = pendingBagSelection else { return }
            pendingBagSelection = nil
            Task { if isEditing { await viewModel.addBags(ids) } }
        }) {
            SelectLuggageSheet(luggage: viewModel.bagsAvailableToAdd, initialSelection: []) { ids in
                pendingBagSelection = ids
            }
            .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
        }
        .alert("Remover \(bagToRemove?.name ?? "bagagem") da viagem?", isPresented: Binding(
            get: { bagToRemove != nil }, set: { if !$0 { bagToRemove = nil } }
        ), presenting: bagToRemove) { bag in
            Button("Remover", role: .destructive) {
                if viewModel.selectedLuggageID == bag.id { clearDraft() }
                Task { if isEditing { await viewModel.removeBag(bag.id) } }
            }
            Button("Cancelar", role: .cancel) { }
        } message: { _ in
            Text("A bagagem e seus itens sairão desta viagem. A bagagem continuará disponível em Minhas Bagagens.")
        }
        .alert("Reiniciar lista?", isPresented: $showingChecklistReset) {
            Button("Cancelar", role: .cancel) { }
            Button("Reiniciar", role: .destructive) {
                Task { await viewModel.resetChecklist() }
            }
        } message: {
            Text("A lista ficará em aberto. Os itens de todas as bagagens desta viagem serão desmarcados, sem alterar as quantidades.")
        }
        .alert("Concluir lista?", isPresented: $showingChecklistCompletion) {
            Button("Cancelar", role: .cancel) { }

            Button("Concluir") {
                let tab = coordinator.currentTab
                let path = coordinator.path
                Task {
                    guard await viewModel.completeChecklist(),
                          coordinator.currentTab == tab,
                          coordinator.path == path else { return }
                    coordinator.push(.packingDone)
                }
            }
        } message: {
            Text("A lista será concluída mesmo que existam itens desmarcados. Você poderá continuar editando os itens quando quiser.")
        }
    }
    
    /// Starts editing when needed and opens the appropriate luggage flow.
    private func addLuggage() {
        if !isEditing {
            onBeginEditing()
        }

        guard isEditing else { return }

        if viewModel.hasRegisteredLuggage {
            openBagPicker()
        } else {
            coordinator.presentSheet(.createBag)
        }
    }
    
    private func openBagPicker() {
        guard commitDraft() else { return }
        showingLuggagePicker = true
    }

    private var bagSelection: Binding<UUID?> {
        Binding(
            get: { viewModel.selectedLuggageID },
            set: { id in
                guard commitDraft() else { return }
                viewModel.selectedLuggageID = id
            }
        )
    }

    /// Summary header displaying trip info, occupation progress bar, and luggage illustration.
    private func summaryCard(_ trip: Trip) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: MallaTheme.itemSpacing) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Resumo das informações")
                        .font(.jakarta(11)).foregroundStyle(MallaTheme.DarkGreen)
                    Text(trip.destination).font(.serif(22)).foregroundStyle(MallaTheme.DarkGreen)
                    Text("\(trip.periodText) • \(trip.nights) noites • \(trip.type.rawValue)")
                        .font(.jakarta(12)).foregroundStyle(MallaTheme.DarkGreen)
                    if viewModel.hasBags {
                        Text(viewModel.occupationSummaryText)
                            .font(.jakarta(11, weight: .semibold))
                            .foregroundStyle(
                                viewModel.isLuggageFull ? MallaTheme.danger : MallaTheme.DarkGreen
                            )
                            .padding(.top, 8)

                        ProgressView(value: viewModel.progress)
                            .tint(viewModel.isLuggageFull ? MallaTheme.danger : MallaTheme.DarkGreen)
                            .animation(.snappy, value: viewModel.progress)
                            .accessibilityLabel("Ocupação da mala")
                            .accessibilityValue("\(viewModel.luggageOccupation.percentage)%")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)

                if let selectedBag = viewModel.selectedBag {
                    Image(selectedBag.liters.imageName)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 76, height: 76)
                        .accessibilityHidden(true)
                }
            }

            if viewModel.hasBags, let caption = viewModel.customItemCaption {
                Label(caption, systemImage: "info.circle")
                    .font(.jakarta(11))
                    .foregroundStyle(MallaTheme.DarkGreen)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(MallaTheme.margin)
        .background(RoundedRectangle(cornerRadius: MallaTheme.cardRadius).fill(MallaTheme.sage))
    }
    
    // MARK: Linhas

    @ViewBuilder
    private var itemSections: some View {
        let otherItems = viewModel.items(essential: false)
        let hasEssentials = viewModel.hasEssentialItems

        if !isEditing && !hasEssentials && otherItems.isEmpty {
            emptyMessage("Nenhum item sugerido para esta mala. Toque no lápis para adicionar itens.")
        } else {
            EssentialsCard(isExpanded: $essentialsExpanded, hasItems: hasEssentials, isEditing: isEditing) {
                if isEditing { addRow(title: "Adicionar item essencial", essential: true) }
                ForEach(viewModel.items(essential: true)) { item in itemRow(item, dark: true) }
            }

            if otherItems.isEmpty {
                emptyMessage("Nenhum outro item sugerido para esta mala.")
            } else {
                SectionLabel("Outros itens").padding(.top, 4)
            }

            if isEditing || !otherItems.isEmpty {
                VStack(spacing: 0) {
                    if isEditing { addRow(title: "Adicionar item", essential: false) }
                    ForEach(otherItems) { item in
                        itemRow(item, dark: false)
                        Divider().padding(.leading, 34)
                    }
                }
                .padding(.horizontal, 10)
            }
        }
    }

    private func emptyMessage(_ message: LocalizedStringKey) -> some View {
        Label(message, systemImage: "info.circle")
            .font(.jakarta(14))
            .foregroundStyle(MallaTheme.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
    
    @ViewBuilder
    private func addRow(title: String, essential: Bool) -> some View {
        if draft.essential == essential {
            HStack(spacing: 12) {
                Button { commitDraft() } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(MallaTheme.add)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Confirmar novo item")
                TextField("", text: $draft.name, prompt: Text("Nome do item")
                    .foregroundColor(essential ? .white.opacity(0.6) : MallaTheme.textSecondary.opacity(0.7)))
                .font(.jakarta(14)).foregroundStyle(essential ? Color.white : MallaTheme.textSecondary)
                .focused($draftFocused).submitLabel(.done).onSubmit { commitDraft() }
                .onAppear { draftFocused = true }
                Menu {
                    Picker("Quantidade", selection: $draft.quantity) {
                        ForEach(1...30, id: \.self) { Text("\($0)x").tag($0) }
                    }
                } label: {
                    QuantityGlassButtonLabel(quantity: draft.quantity, onDarkSurface: essential)
                }
                .accessibilityLabel("Quantidade do novo item")
                .accessibilityValue("\(draft.quantity)x")
            }
            .frame(minHeight: MallaTheme.rowHeight)
        } else {
            Button {
                guard commitDraft() else { return }
                if essential { essentialsExpanded = true }
                draft.name = ""
                draft.quantity = 1
                draft.essential = essential
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "plus.circle.fill").font(.system(size: 22)).foregroundStyle(MallaTheme.add)
                    Text(title).font(.jakarta(14)).foregroundStyle(essential ? Color.white : MallaTheme.primary)
                    Spacer()
                    QuantityGlassButtonLabel(quantity: 1, onDarkSurface: essential)
                }
                .frame(minHeight: MallaTheme.rowHeight).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
    
    @ViewBuilder
    private func itemRow(_ item: Items, dark: Bool) -> some View {
        if isEditing {
            HStack(spacing: 12) {
                Button { Task { if isEditing { await viewModel.remove(item.id) } } } label: {
                    Image(systemName: "minus.circle.fill").font(.system(size: 22)).foregroundStyle(MallaTheme.remove)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remover \(item.name)")
                Text(item.name).font(.jakarta(14)).foregroundStyle(dark ? Color.white : MallaTheme.primary)
                Spacer()
                Menu {
                    Picker("Quantidade", selection: Binding(get: { item.quantity }, set: { value in
                        Task { if isEditing { await viewModel.setQuantity(item.id, value) } }
                    })) {
                        ForEach(1...30, id: \.self) { Text("\($0)x").tag($0) }
                    }
                } label: {
                    QuantityGlassButtonLabel(quantity: item.quantity, onDarkSurface: dark)
                }
                .accessibilityLabel("Quantidade de \(item.name)")
                .accessibilityValue("\(item.quantity)x")
            }
            .frame(minHeight: MallaTheme.rowHeight)
        } else {
            ChecklistVisualRow(item: item, dark: dark,
                               onToggle: { Task { await viewModel.toggle(item) } },
                               onDragChanged: { updateDrag(at: $0) },
                               onDragEnded: { dragVisited.removeAll() })
        }
    }
    
    // MARK: Ações da View (só visual / navegação)
    
    /// Marks checklist items swept over by a vertical drag gesture across the checkmark column.
    private func updateDrag(at point: CGPoint) {
        guard let id = checkmarkFrames.first(where: { $0.value.contains(point) })?.key,
              !dragVisited.contains(id) else { return }
        dragVisited.insert(id)
        if let item = viewModel.items.first(where: { $0.id == id }), !item.isChecked {
            Task { await viewModel.toggle(item) }
        }
    }
    
    private func clearDraft() {
        draft = ChecklistItemDraft()
        draftFocused = false
    }

    @discardableResult
    private func commitDraft() -> Bool {
        guard draft.commit(to: viewModel) else { return false }
        draftFocused = false
        return true
    }
}
