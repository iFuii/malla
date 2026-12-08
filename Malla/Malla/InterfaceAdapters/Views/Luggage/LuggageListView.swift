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
/// (`luggages == nil`), an empty state when there is no luggage, and the grid.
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
                            .font(.system(size: 20, weight: .medium))
                            .foregroundStyle(MallaTheme.primary)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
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
                    if viewModel.luggages == nil {
                        // [AUDIT V5] First load still running: do not claim "no luggage" yet.
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 48)
                            .accessibilityLabel("Carregando bagagens")
                    } else if (viewModel.luggages ?? []).isEmpty {
                        EmptyStateView(systemName: "suitcase", title: "Nenhuma bagagem cadastrada",
                                       message: viewModel.errorMessage.isEmpty
                                           ? "Cadastre suas malas para selecioná-las em suas viagens e organizar tudo o que vai levar em cada uma."
                                           : viewModel.errorMessage)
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
                                    Button { coordinator.push(.bagDetails(bag.id)) } label: {
                                        Label("Editar", systemImage: "pencil")
                                    }
                                    Button(role: .destructive) {
                                        Task {
                                            await viewModel.delete(bag.id)
                                            await viewModel.load()
                                        }
                                    } label: {
                                        Label("Excluir", systemImage: "trash")
                                    }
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
        .task { await viewModel.load() }
        .alert("Tudo certo", isPresented: $state.showSucessAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.sucessAlertMessage)
        }
        .alert("Algo deu errado", isPresented: $state.showErrorAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage)
        }
        .onChange(of: coordinator.luggagePath.count) { _, count in
            if count == 0 { Task { await viewModel.load() } }
        }
        .onChange(of: coordinator.sheet) { oldValue, newValue in
            if oldValue == .createBag && newValue == nil { Task { await viewModel.load() } }
        }
    }
}
