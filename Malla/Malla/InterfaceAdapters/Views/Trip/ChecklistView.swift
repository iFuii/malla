//
//  ChecklistView.swift
//  Malla
//
//  Tela "Checklist da viagem" com o visual aprovado.
//  Estado e regras (progresso, filtro por bagagem, ida → volta, persistência) estão no
//  `ChecklistViewModel`. A View guarda apenas estado visual: modo de edição, rascunho do novo item,
//  seção expandida e o arrasto para marcar vários itens.
//
import SwiftUI
import TipKit

/// The trip checklist screen: summary card, luggage chips, essential and other items, and the
/// edit / conclude actions.
///
/// State and rules (progress, per-luggage filter, outbound → return cycle, persistence) live in
/// ``ChecklistViewModel``. The view keeps only visual state (edit mode, the new-item draft, the
/// expanded section, and the drag that checks several items).
///
/// Navigation happens only after the view model reports a successful operation, so a failed write
/// keeps the user on the screen where the error message is shown.
struct ChecklistView: View {
    @State private var viewModel: ChecklistViewModel
    @Environment(Coordinator.self) private var coordinator
    @State private var isEditing = false
    @State private var essentialsExpanded = true
    @State private var showingLuggagePicker = false
    @State private var showingRemoveBag = false
    @State private var checkmarkFrames: [UUID: CGRect] = [:]
    @State private var dragVisited: Set<UUID> = []
    @State private var draftEssential: Bool?
    @State private var newName = ""
    @State private var newQuantity = 1
    @FocusState private var draftFocused: Bool
    private let organizeTip = OrganizeChecklistTip()

    init(viewModel: ChecklistViewModel) { _viewModel = State(initialValue: viewModel) }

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
        .background(MallaTheme.background.ignoresSafeArea())
        .appNavigationTitle("Checklist da viagem")
        .toolbar(.hidden, for: .tabBar)
        .task { await viewModel.load() }
    }

    // MARK: Conteúdo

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
                BagChips(bags: viewModel.bags, selected: Bindable(viewModel).selectedLuggageID,
                         onAdd: isEditing ? { showingLuggagePicker = true } : nil)

                EssentialsCard(
                    isExpanded: $essentialsExpanded,
                    isExpandable: isEditing || viewModel.hasEssentialItems
                ) {
                    if isEditing { addRow(title: "Adicionar item essencial", essential: true) }
                    ForEach(viewModel.items(essential: true)) { item in itemRow(item, dark: true) }
                }

                SectionLabel("Outros itens").padding(.top, 4)
                VStack(spacing: 0) {
                    if isEditing { addRow(title: "Adicionar item", essential: false) }
                    ForEach(viewModel.items(essential: false)) { item in
                        itemRow(item, dark: false)
                        Divider().padding(.leading, 34)
                    }
                }
                .padding(.horizontal, 10)

                if let error = viewModel.errorMessage {
                    Text(error).font(.jakarta(13)).foregroundStyle(MallaTheme.danger)
                }
            }
            .padding(.horizontal, MallaTheme.margin).padding(.top, 8).padding(.bottom, 20)
            .coordinateSpace(.named("checklist"))
        }
        .scrollDismissesKeyboard(.interactively)
        .onPreferenceChange(ChecklistFramePreferenceKey.self) { checkmarkFrames = $0 }
        .toolbar {
            if !isEditing {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        organizeTip.invalidate(reason: .actionPerformed)
                        withAnimation(.snappy) {
                            essentialsExpanded = true
                            isEditing = true
                        }
                    } label: { Image(systemName: "square.and.pencil").foregroundStyle(.black) }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Editar checklist")
                    .popoverTip(organizeTip, arrowEdge: .top)
                    .tipViewStyle(AppTipStyle())
                }
            } else {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        coordinator.presentSheet(.createTripLuggage(trip.id))
                    } label: {
                        Image(systemName: "suitcase.rolling.fill")
                            .foregroundStyle(MallaTheme.primary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Nova bagagem da viagem")
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            BottomBar {
                if isEditing {
                    PrimaryButton("Salvar alterações", isWide: true) {
                        Task {
                            await commitDraftAsync()
                            guard viewModel.errorMessage == nil else { return }
                            if await viewModel.saveAndFinishEditing() {
                                withAnimation(.snappy) { isEditing = false }
                            }
                        }
                    }
                    if let bag = viewModel.selectedBag {
                        PrimaryButton("Excluir \(bag.name)", style: .secondary, isWide: true,
                                      isEnabled: viewModel.canRemoveBag) { showingRemoveBag = true }
                    }
                } else {
                    if !viewModel.isReturnCompleted {
                        PrimaryButton("Concluir Lista", isWide: true) { concludeList() }
                    }
                    PrimaryButton("Salvar alterações", style: .secondary, isWide: true) {
                        Task { if await viewModel.saveAndFinishEditing() { coordinator.pop() } }
                    }
                }
            }
        }
        .sheet(isPresented: $showingLuggagePicker) {
            SelectLuggageSheet(luggage: viewModel.bagsAvailableToAdd, initialSelection: []) { ids in
                Task { await viewModel.addBags(ids) }
            }
            .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
        }
        .alert("Excluir \(viewModel.selectedBag?.name ?? "mala")?", isPresented: $showingRemoveBag) {
            Button("Excluir", role: .destructive) { Task { await viewModel.removeSelectedBag() } }
            Button("Cancelar", role: .cancel) { }
        } message: {
            Text("A mala e os itens dela serão removidos desta viagem. Ela continuará cadastrada em Minhas Bagagens.")
        }
        .alert(
            "Terminou de arrumar suas malas?",
            isPresented: Bindable(viewModel).isShowingFinishPackingAlert
        ) {
            Button("Voltar à lista", role: .cancel) {
                viewModel.cancelFinishPacking()
            }
            Button("Finalizar") {
                Task {
                    if await viewModel.closeOutbound() {
                        coordinator.push(.packingDone)
                    }
                }
            }
        } message: {
            Text("Ao confirmar, sua lista de ida será fechada e não poderá mais ser editada. Você ainda poderá adicionar itens à lista de volta.")
        }
        .onAppear { Task { await viewModel.loadLuggage() } }
        .onChange(of: coordinator.sheet) { oldValue, newValue in
            if case .createTripLuggage = oldValue, newValue == nil {
                Task { await viewModel.loadLuggage() }
            }
        }
    }

    /// [ViewThatFits] Texto + ilustração da mala lado a lado; empilhados se não couberem.
    private func summaryCard(_ trip: Trip) -> some View {
        AdaptiveStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Resumo das informações • Lista de \(viewModel.leg.rawValue.lowercased())")
                    .font(.jakarta(11)).foregroundStyle(MallaTheme.secondary)
                Text(trip.destination).font(.serif(22)).foregroundStyle(MallaTheme.primary)
                Text("\(trip.periodText) • \(trip.nights) noites • \(trip.type.rawValue)")
                    .font(.jakarta(12)).foregroundStyle(MallaTheme.secondary)
                Text(viewModel.occupationSummaryText)
                    .font(.jakarta(11, weight: .semibold))
                    .foregroundStyle(viewModel.isLuggageFull ? MallaTheme.danger : MallaTheme.secondary)
                    .padding(.top, 8)
                ProgressView(value: viewModel.progress)
                    .tint(viewModel.isLuggageFull ? MallaTheme.danger : MallaTheme.secondary)
                    .animation(.snappy, value: viewModel.progress)
                    .accessibilityLabel("Ocupação da mala")
                    .accessibilityValue("\(viewModel.luggageOccupation.percentage)%")
                if let caption = viewModel.customItemCaption {
                    Label(caption, systemImage: "info.circle")
                        .font(.jakarta(11))
                        .foregroundStyle(MallaTheme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(viewModel.selectedBag?.liters.imageName ?? LitersModel.l.imageName)
                .resizable().scaledToFit().frame(width: 76, height: 76)
                .accessibilityHidden(true)
        }
        .padding(MallaTheme.margin)
        .background(RoundedRectangle(cornerRadius: MallaTheme.cardRadius).fill(MallaTheme.sage))
    }

    // MARK: Linhas

    @ViewBuilder
    private func addRow(title: String, essential: Bool) -> some View {
        if draftEssential == essential {
            VStack(alignment: .leading, spacing: 4) {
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
                        .font(.jakarta(14)).foregroundStyle(essential ? Color.white : MallaTheme.primary)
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
                Label(viewModel.addCustomItemHelperCaption, systemImage: "info.circle")
                    .font(.jakarta(11))
                    .foregroundStyle(essential ? Color.white.opacity(0.78) : MallaTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 34)
            }
            .padding(.vertical, 4)
            .frame(minHeight: MallaTheme.rowHeight)
        } else {
            Button {
                commitDraft()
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
                Button { Task { await viewModel.remove(item.id) } } label: {
                    Image(systemName: "minus.circle.fill").font(.system(size: 22)).foregroundStyle(MallaTheme.remove)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remover \(item.name)")
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name).font(.jakarta(14)).foregroundStyle(dark ? Color.white : MallaTheme.primary)
                    if let caption = viewModel.occupationCaption(for: item) {
                        Label(caption, systemImage: "info.circle")
                            .font(.jakarta(11))
                            .foregroundStyle(dark ? Color.white.opacity(0.75) : MallaTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer()
                Menu {
                    Picker("Quantidade", selection: Binding(get: { item.quantity }, set: { value in
                        Task { await viewModel.setQuantity(item.id, value) }
                    })) {
                        ForEach(1...30, id: \.self) { Text("\($0)x").tag($0) }
                    }
                } label: {
                    QuantityGlassButtonLabel(quantity: item.quantity, onDarkSurface: dark)
                }
                .accessibilityLabel("Quantidade de \(item.name)")
                .accessibilityValue("\(item.quantity)x")
            }
            .padding(.vertical, viewModel.occupationCaption(for: item) == nil ? 0 : 4)
            .frame(minHeight: MallaTheme.rowHeight)
        } else {
            ChecklistVisualRow(item: item, dark: dark,
                               caption: viewModel.occupationCaption(for: item),
                               onToggle: { Task { await viewModel.toggle(item) } },
                               onDragChanged: { updateDrag(at: $0) },
                               onDragEnded: { dragVisited.removeAll() })
        }
    }

    // MARK: Ações da View (só visual / navegação)

    /// Arrastar o dedo sobre os círculos marca vários itens de uma vez.
    private func updateDrag(at point: CGPoint) {
        guard let id = checkmarkFrames.first(where: { $0.value.contains(point) })?.key,
              !dragVisited.contains(id) else { return }
        dragVisited.insert(id)
        if let item = viewModel.items.first(where: { $0.id == id }), !item.isChecked {
            Task { await viewModel.toggle(item) }
        }
    }

    /// "Concluir Lista": na volta, finaliza a viagem; na ida, confirma o fechamento da mala e abre
    /// a tela "Boa Viagem!". A navegação fica aqui (View + Coordinator); a regra, no ViewModel.
    private func concludeList() {
        if viewModel.isReturnLeg {
            Task { if await viewModel.finishReturn() { coordinator.popToRoot() } }
            return
        }
        viewModel.requestFinishPacking()
    }

    private func consumeDraft() -> (name: String, essential: Bool, quantity: Int)? {
        guard let essential = draftEssential else { return nil }
        let value = newName
        let quantity = newQuantity
        newName = ""
        newQuantity = 1
        draftEssential = nil
        draftFocused = false
        return (value, essential, quantity)
    }

    private func commitDraft() {
        guard let draft = consumeDraft() else { return }
        Task {
            await viewModel.addItem(
                name: draft.name,
                essential: draft.essential,
                quantity: draft.quantity
            )
        }
    }

    private func commitDraftAsync() async {
        guard let draft = consumeDraft() else { return }
        await viewModel.addItem(
            name: draft.name,
            essential: draft.essential,
            quantity: draft.quantity
        )
    }
}
