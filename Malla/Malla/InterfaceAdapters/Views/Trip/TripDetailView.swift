import SwiftUI
import TipKit

/// Coordinates one editing session across the checklist and the trip form.
/// Only confirmation writes the draft. Switching tabs just shares the pending changes.
struct TripDetailView: View {
    private enum Section { case checklist, information }

    @Environment(Coordinator.self) private var coordinator
    @State private var selectedSection: Section
    @State private var checklistViewModel: ChecklistViewModel
    @State private var editor: PlanTripViewModel?
    @State private var itemDraft = ChecklistItemDraft()
    @State private var startEditingOnLoad: Bool
    @State private var isWorking = false
    @State private var validationRequest = 0
    @State private var saveError: String?
    private let makeEditor: () -> PlanTripViewModel
    private let organizeTip = OrganizeChecklistTip()

    private var busy: Bool { isWorking || checklistViewModel.isSavingChecklist }

    init(checklistViewModel: ChecklistViewModel, startEditing: Bool = false,
         makeEditor: @escaping () -> PlanTripViewModel) {
        _checklistViewModel = State(initialValue: checklistViewModel)
        _selectedSection = State(initialValue: startEditing ? .information : .checklist)
        _startEditingOnLoad = State(initialValue: startEditing)
        self.makeEditor = makeEditor
    }

    var body: some View {
        VStack(spacing: MallaTheme.sectionSpacing) {
            MallaSegmentedControl(
                selection: Binding(get: { selectedSection }, set: switchSection),
                first: (title: "Checklist", value: .checklist),
                second: (title: "Informações", value: .information)
            )
            .padding(.horizontal, MallaTheme.margin)

            switch selectedSection {
            case .checklist:
                ChecklistView(viewModel: checklistViewModel, draftSummary: editor?.draftSummary, draft: $itemDraft, onBeginEditing: beginEditing)
            case .information:
                information
            }
        }
        .disabled(busy)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.top, 8)
        .background(MallaTheme.background.ignoresSafeArea())
        .appNavigationTitle(editor == nil ? "Detalhes da Viagem" : "Editar Viagem")
        .navigationBarBackButtonHidden(editor != nil)
        .toolbar(.hidden, for: .tabBar)
        .toolbar { editToolbar }
        .task {
            await checklistViewModel.load()
            if startEditingOnLoad && !Task.isCancelled {
                startEditingOnLoad = false
                beginEditing()
            }
        }
        .onChange(of: coordinator.sheet) { oldValue, newValue in
            guard oldValue == .createBag, newValue == nil, selectedSection == .checklist else { return }
            refreshCreatedLuggage()
        }
        .onChange(of: editor?.selectedLuggageIDs) { _, ids in
            guard selectedSection == .information, !busy, let editor,
                  let trip = checklistViewModel.trip, trip.lastDeletedLuggageID != nil,
                  ids != trip.luggageIDs else { return }
            isWorking = true
            Task {
                defer { isWorking = false }
                _ = await stageEditorBags(editor)
            }
        }
        .alert("Recuperar itens?", isPresented: Binding(
            get: { checklistViewModel.recoveryOffer != nil && !coordinator.isSheetVisible },
            set: { if !$0 { checklistViewModel.dismissRecovery() } }
        ), presenting: checklistViewModel.recoveryOffer) { offer in
            ForEach(offer.destinations) { bag in
                Button(offer.destinations.count == 1 ? "Recuperar" : bag.name) {
                    checklistViewModel.stageRecovery(offer, into: bag.id)
                }
            }
            Button("Agora não", role: .cancel) { checklistViewModel.dismissRecovery() }
        } message: { offer in
            if offer.destinations.count == 1, let bag = offer.destinations.first {
                Text("Deseja recuperar os itens de “\(offer.sourceName)” em “\(bag.name)” nesta viagem?")
            } else {
                Text("Em qual bagagem deseja recuperar os itens de “\(offer.sourceName)” nesta viagem?")
            }
        }
        .alert("Não foi possível salvar", isPresented: Binding(
            get: { saveError != nil }, set: { if !$0 { saveError = nil } }
        )) {
            Button("OK") { saveError = nil }
        } message: {
            Text(saveError ?? "")
        }
    }

    @ViewBuilder
    private var information: some View {
        if let editor {
            PlanTripView(viewModel: editor, validationRequest: validationRequest)
        } else if checklistViewModel.state == .loading {
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let trip = checklistViewModel.trip {
            TripInformationView(trip: trip, bags: checklistViewModel.bags)
        } else {
            ContentUnavailableView("Viagem não encontrada", systemImage: "airplane")
        }
    }

    @ToolbarContentBuilder
    private var editToolbar: some ToolbarContent {
        if editor != nil {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    checklistViewModel.cancelEditing()
                    itemDraft = ChecklistItemDraft()
                    editor = nil
                } label: {
                    Image(systemName: "xmark").foregroundStyle(MallaTheme.titleNormal)
                }
                .disabled(busy)
                .accessibilityLabel("Descartar alterações")
            }
            ToolbarItem(placement: .topBarTrailing) {
                confirmButton
                    .tint(MallaTheme.greenAny)
                    .disabled(busy)
                    .accessibilityLabel("Confirmar alterações")
            }
        } else if checklistViewModel.state == .ready {
            ToolbarItem(placement: .topBarTrailing) {
                let edit = Button(action: beginEditing) {
                    Image(systemName: "pencil").foregroundStyle(MallaTheme.titleNormal)
                }
                .disabled(!checklistViewModel.canBeginEditing || busy)
                .accessibilityLabel("Editar viagem e checklist")
                if selectedSection == .checklist {
                    edit.popoverTip(organizeTip, arrowEdge: .top).tipViewStyle(AppTipStyle())
                } else {
                    edit
                }
            }
        }
    }

    @ViewBuilder
    private var confirmButton: some View {
        let button = Button(action: confirm) {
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

    private func beginEditing() {
        guard !busy, checklistViewModel.canBeginEditing, let trip = checklistViewModel.trip else { return }
        organizeTip.invalidate(reason: .actionPerformed)
        let draft = makeEditor()
        draft.prepareForDetails(trip, luggage: checklistViewModel.luggage)
        checklistViewModel.beginEditing()
        editor = draft
    }

    /// The checklist can present the creation form while the planning tab is offscreen.
    private func refreshCreatedLuggage() {
        guard !busy, let editor else { return }
        isWorking = true
        Task {
            defer { isWorking = false }
            guard await editor.loadLuggage() else {
                saveError = editor.errorMessage
                return
            }
            guard !editor.selectedLuggageIDs.isEmpty else { return }
            _ = await stageEditorBags(editor)
        }
    }

    private func switchSection(_ target: Section) {
        guard !busy, target != selectedSection else { return }
        guard let editor else {
            selectedSection = target
            return
        }
        isWorking = true
        Task {
            defer { isWorking = false }
            guard await syncDraft(editor) else { return }
            withAnimation(.snappy) { selectedSection = target }
        }
    }

    /// The visible tab owns the current bag selection until the next switch or save.
    private func syncDraft(_ editor: PlanTripViewModel) async -> Bool {
        if selectedSection == .information { return await stageEditorBags(editor) }
        guard itemDraft.commit(to: checklistViewModel), let trip = checklistViewModel.trip else { return false }
        editor.setSelectedLuggageIDs(trip.luggageIDs)
        return true
    }

    private func stageEditorBags(_ editor: PlanTripViewModel) async -> Bool {
        let success = await checklistViewModel.stageBags(editor.selectedLuggageIDs, available: editor.availableLuggage)
        if !success { saveError = checklistViewModel.errorMessage }
        return success
    }

    private func confirm() {
        guard !busy, let editor else { return }
        isWorking = true
        Task {
            defer { isWorking = false }
            guard await syncDraft(editor), checklistViewModel.recoveryOffer == nil else { return }
            if editor.hasPlanChanges {
                guard let saved = await editor.generateList(checklistEdits: checklistViewModel.pendingEdits) else {
                    if !editor.visibleValidationErrors.isEmpty {
                        selectedSection = .information
                        validationRequest += 1
                    } else {
                        saveError = editor.errorMessage
                    }
                    return
                }
                await checklistViewModel.applySavedPlan(saved, luggage: editor.availableLuggage)
            } else if !(await checklistViewModel.saveAndFinishEditing()) {
                saveError = checklistViewModel.errorMessage
                return
            }
            self.editor = nil
        }
    }
}
