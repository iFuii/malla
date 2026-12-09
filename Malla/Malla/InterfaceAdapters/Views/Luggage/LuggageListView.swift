//
//  LuggageListView.swift
//  Malla
//
//  [NOVO] Tela "Minhas Bagagens" com o visual aprovado. Substitui o esqueleto `BagsView` (que
//  tinha só TODOs; o arquivo foi mantido, sem uso). Usa o `LuggageListViewModel` do Leonardo.
//

import SwiftUI
import TipKit

/// The "My Luggage" screen: a banner, an adaptive grid of luggage cards, and a button that
/// opens the creation sheet.
///
/// All state and rules live in ``LuggageListViewModel``; this view only renders it and forwards
/// navigation to the ``Coordinator``.
///
/// The content has three states: a progress indicator while the first load is running
/// (``LuggageListViewModel/isLoading``), an empty state when there is no luggage
/// (``LuggageListViewModel/isEmpty``), and the grid.
struct LuggageListView: View {
    @State private var viewModel: LuggageListViewModel
    @Environment(Coordinator.self) private var coordinator
    private let reuseLuggageTip = ReuseLuggageTip()

    init(viewModel: LuggageListViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        @Bindable var state = viewModel

        ScrollView {
            VStack(alignment: .leading, spacing: MallaTheme.sectionSpacing) {
                ScreenHeader(title: "Minhas Bagagens") {
                    Button {
                        reuseLuggageTip.invalidate(reason: .actionPerformed)
                        coordinator.presentSheet(.createBag)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(MallaTheme.primary)
                            .frame(width: 44, height: 44)
                            .contentShape(Circle())
                            .glassSurface(in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Nova bagagem")
                    .popoverTip(reuseLuggageTip, arrowEdge: .top)
                    .tipViewStyle(AppTipStyle())
                }

                Banner(title: "Cada mala\numa história",
                       subtitle: "Escolha e confirme os pertences\nque você irá levar.",
                       imageName: LitersModel.xl.imageName, color: MallaTheme.accent)

                VStack(alignment: .leading, spacing: MallaTheme.itemSpacing) {
                    SectionLabel("Bagagens")
                    if viewModel.isLoading {
                        // [AUDIT V5] First load still running: do not claim "no luggage" yet.
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 48)
                            .accessibilityLabel("Carregando bagagens")
                    } else if viewModel.isEmpty {
                        EmptyStateView(systemName: "suitcase", title: "Nenhuma bagagem cadastrada",
                                       message: viewModel.emptyStateMessage)
                    } else {
                        // Grade adaptativa: 1, 2, 3… colunas conforme a largura (iPhone pequeno,
                        // paisagem, iPad). Cada card pede no mínimo 150pt.
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                            ForEach(viewModel.luggages ?? []) { bag in
                                Button { coordinator.push(.bagDetails(bag.id)) } label: {
                                    BagVisualCard(luggage: bag)
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Group {
                                        Button { coordinator.push(.bagDetails(bag.id)) } label: {
                                            Label("Editar", systemImage: "pencil")
                                        }
                                        Button { coordinator.push(.tripItems(bag.id)) } label: {
                                            Label("Itens da bagagem", systemImage: "checklist")
                                        }
                                        Button(role: .destructive) {
                                            viewModel.requestDelete(bag)
                                        } label: {
                                            Label("Excluir", systemImage: "trash")
                                        }
                                    }
                                    .tint(nil)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, MallaTheme.margin)
        }
        .background(MallaTheme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .preferredColorScheme(.light)
        .environment(\.colorScheme, .light)
        .task { await viewModel.load() }
        .alert("Tudo certo", isPresented: $state.showSuccessAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.successAlertMessage)
        }
        .alert("Algo deu errado", isPresented: $state.showErrorAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage)
        }
        .alert(
            "Excluir bagagem?",
            isPresented: $state.isShowingDeleteConfirmation,
            presenting: viewModel.luggageToDelete
        ) { bag in
            Button("Excluir", role: .destructive) {
                Task { await viewModel.confirmDelete(bag) }
            }
            Button("Cancelar", role: .cancel) {
                viewModel.cancelDelete()
            }
        } message: { bag in
            Text("A bagagem \"\(bag.name)\" será removida permanentemente. Esta ação não pode ser desfeita.")
        }
        .onChange(of: coordinator.luggagePath.count) { _, count in
            if count == 0 { Task { await viewModel.load() } }
        }
        .onChange(of: coordinator.sheet) { oldValue, newValue in
            if oldValue == .createBag && newValue == nil { Task { await viewModel.load() } }
        }
    }
}
