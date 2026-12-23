//
//  ChecklistView.swift
//  Malla
//

import SwiftUI
import TipKit

/// Displays the selected bag and the completion status of the entire checklist.
///
/// ``TripDetailView`` owns the shared ``ChecklistViewModel``. This view keeps the
/// unfinished text field, gestures and dialogs in local state. The view model
/// owns the edit session and commits its changes when the user confirms.
struct ChecklistView: View {
    @Bindable var viewModel: ChecklistViewModel
    @Environment(Coordinator.self) private var coordinator
    private var isEditing: Bool { viewModel.isEditing }
    @State private var essentialsExpanded = true
    @State private var showingLuggagePicker = false
    @State private var showingRemoveBag = false
    @State private var showingChecklistCompletion = false
    @State private var showingChecklistReset = false
    @State private var checkmarkFrames: [UUID: CGRect] = [:]
    @State private var dragVisited: Set<UUID> = []
    @State private var draftEssential: Bool?
    @State private var newName = ""
    @State private var newQuantity = 1
    @FocusState private var draftFocused: Bool
    private let organizeTip = OrganizeChecklistTip()
    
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

    private func content(_ trip: Trip) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MallaTheme.sectionSpacing) {
                VStack(alignment: .leading, spacing: MallaTheme.itemSpacing) {
                    summaryCard(trip)
                    if let warning = viewModel.fullLuggageWarning {
                        LuggageFullWarningBanner(warning: warning)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
                .animation(.snappy, value: viewModel.fullLuggageWarning)
                BagChips(bags: viewModel.bags, selected: bagSelection,
                         onAdd: isEditing ? { openBagPicker() } : nil)
                
                itemSections
                
                if let error = viewModel.errorMessage {
                    Text(error).font(.jakarta(13)).foregroundStyle(MallaTheme.danger)
                }
                if !isEditing && !viewModel.isReturnCompleted {
                    checklistActions
                }
            }
            .padding(.horizontal, MallaTheme.margin).padding(.top, 8).padding(.bottom, 20)
            .coordinateSpace(.named("checklist"))
        }
        .scrollDismissesKeyboard(.interactively)
        .onPreferenceChange(ChecklistFramePreferenceKey.self) { checkmarkFrames = $0 }
        .toolbar { checklistToolbar }
        .safeAreaInset(edge: .bottom) {
            if isEditing, viewModel.canRemoveBag, let bag = viewModel.selectedBag {
                BottomBar {
                    PrimaryButton("Excluir \(bag.name)", style: .secondary, isWide: true) {
                        showingRemoveBag = true
                    }
                }
            }
        }
        .disabled(viewModel.isSavingChecklist)
        .sheet(isPresented: $showingLuggagePicker) {
            SelectLuggageSheet(luggage: viewModel.bagsAvailableToAdd, initialSelection: []) { ids in
                Task { if isEditing { await viewModel.addBags(ids) } }
            }
            .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
        }
        .alert("Excluir \(viewModel.selectedBag?.name ?? "mala")?", isPresented: $showingRemoveBag) {
            Button("Excluir", role: .destructive) {
                clearDraft()
                Task { if isEditing { await viewModel.removeSelectedBag() } }
            }
            Button("Cancelar", role: .cancel) { }
        } message: {
            Text("A mala e os itens dela serão removidos desta viagem. Ela continuará cadastrada em Minhas Bagagens.")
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

    @ToolbarContentBuilder
    private var checklistToolbar: some ToolbarContent {
        if isEditing {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    clearDraft()
                    withAnimation(.snappy) { viewModel.cancelEditing() }
                } label: {
                    Image(systemName: "xmark").foregroundStyle(MallaTheme.titleNormal)
                }
                .disabled(viewModel.isSavingChecklist)
                .accessibilityLabel("Descartar alterações")
            }
            ToolbarItem(placement: .topBarTrailing) {
                confirmButton
                    .tint(MallaTheme.greenAny)
                    .disabled(viewModel.isSavingChecklist)
                    .accessibilityLabel("Confirmar alterações")
            }
        } else {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    organizeTip.invalidate(reason: .actionPerformed)
                    withAnimation(.snappy) {
                        essentialsExpanded = true
                        viewModel.beginEditing()
                    }
                } label: {
                    Image(systemName: "pencil").foregroundStyle(MallaTheme.titleNormal)
                }
                .disabled(!viewModel.canBeginEditing)
                .accessibilityLabel("Editar checklist")
                .popoverTip(organizeTip, arrowEdge: .top)
                .tipViewStyle(AppTipStyle())
            }
        }
    }

    @ViewBuilder
    private var confirmButton: some View {
        let button = Button {
            guard commitDraft() else { return }
            Task { await viewModel.saveAndFinishEditing() }
        } label: {
            Image(systemName: "checkmark")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
        }
        if #available(iOS 26.0, *) {
            button.buttonStyle(.glassProminent).buttonBorderShape(.circle)
        } else {
            button.buttonStyle(.borderedProminent).buttonBorderShape(.circle)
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
                    Text(viewModel.occupationSummaryText)
                        .font(.jakarta(11, weight: .semibold))
                        .foregroundStyle(viewModel.isLuggageFull ? MallaTheme.danger : MallaTheme.DarkGreen)
                        .padding(.top, 8)
                    ProgressView(value: viewModel.progress)
                        .tint(viewModel.isLuggageFull ? MallaTheme.danger : MallaTheme.DarkGreen)
                        .animation(.snappy, value: viewModel.progress)
                        .accessibilityLabel("Ocupação da mala")
                        .accessibilityValue("\(viewModel.luggageOccupation.percentage)%")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)

                Image(viewModel.selectedBag?.liters.imageName ?? LitersModel.l.imageName)
                    .resizable().scaledToFit().frame(width: 76, height: 76)
                    .accessibilityHidden(true)
            }

            if let caption = viewModel.customItemCaption {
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
        if draftEssential == essential {
            HStack(spacing: 12) {
                Button { commitDraft() } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(MallaTheme.add)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Confirmar novo item")
                TextField("", text: $newName, prompt: Text("Nome do item")
                    .foregroundColor(essential ? .white.opacity(0.6) : MallaTheme.textSecondary.opacity(0.7)))
                .font(.jakarta(14)).foregroundStyle(essential ? Color.white : MallaTheme.textSecondary)
                .focused($draftFocused).submitLabel(.done).onSubmit { commitDraft() }
                .onAppear { draftFocused = true }
                Menu {
                    Picker("Quantidade", selection: $newQuantity) {
                        ForEach(1...30, id: \.self) { Text("\($0)x").tag($0) }
                    }
                } label: {
                    QuantityGlassButtonLabel(quantity: newQuantity, onDarkSurface: essential)
                }
                .accessibilityLabel("Quantidade do novo item")
                .accessibilityValue("\(newQuantity)x")
            }
            .frame(minHeight: MallaTheme.rowHeight)
        } else {
            Button {
                guard commitDraft() else { return }
                if essential { essentialsExpanded = true }
                newName = ""
                newQuantity = 1
                draftEssential = essential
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
        newName = ""
        newQuantity = 1
        draftEssential = nil
        draftFocused = false
    }

    @discardableResult
    private func commitDraft() -> Bool {
        guard let essential = draftEssential else { return true }
        if !newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            guard viewModel.stageItem(name: newName, essential: essential, quantity: newQuantity) else {
                return false
            }
        }
        clearDraft()
        return true
    }
}
