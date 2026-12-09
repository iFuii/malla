//
//  SearchTripsView.swift
//  Malla
//
//  [NOVO] Aba Buscar: resultados de viagens e bagagens para o texto digitado na barra de busca
//  (guardada no `Coordinator`). A busca em si é do `SearchViewModel` → `SearchTripsUseCase`.
//

import SwiftUI

struct SearchTripsView: View {
    @State private var viewModel: SearchViewModel
    @Environment(Coordinator.self) private var coordinator

    init(viewModel: SearchViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        let query = coordinator.searchText
        let trips = viewModel.trips
        let luggage = viewModel.luggage
        ScrollView {
            VStack(alignment: .leading, spacing: MallaTheme.itemSpacing) {
                // [ALTERADO] Antes o estado vazio só aparecia com texto digitado. Sem viagens,
                // sem bagagens e sem texto, o ScrollView ficava sem NENHUM conteúdo (altura 0)
                // e, com a barra de busca focada, o layout entrava em loop e a tela quebrava.
                // Agora toda situação vazia mostra um estado vazio.
                if trips.isEmpty && luggage.isEmpty {
                    if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        EmptyStateView(systemName: "magnifyingglass", title: "Busque suas viagens e bagagens",
                                       message: "Digite o destino, a origem ou o nome da bagagem.")
                    } else {
                        EmptyStateView(systemName: "magnifyingglass", title: "Nada encontrado",
                                       message: "Busque pelo destino, pela origem ou pelo nome da bagagem.")
                    }
                }
                if !trips.isEmpty {
                    SectionLabel("Viagens")
                    ForEach(trips) { trip in
                        searchRow(title: trip.destination, detail: "\(trip.periodText) • \(trip.way.rawValue)", icon: "airplane") {
//                            coordinator.currentTab = .trip
                            coordinator.push(.tripDetails(trip.id))
                        }
                    }
                }
                if !luggage.isEmpty {
                    SectionLabel("Bagagens").padding(.top, MallaTheme.itemSpacing)
                    ForEach(luggage) { bag in
                        searchRow(title: bag.name, detail: bag.liters.formattedLabel, icon: "suitcase.rolling") {
                            coordinator.push(.bagDetails(bag.id))
                        }
                    }
                }
            }
            .padding(.horizontal, MallaTheme.margin)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .background(MallaTheme.background.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .toolbarBackground(MallaTheme.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .task { await viewModel.search(coordinator.searchText) }
        .onChange(of: coordinator.searchText) { _, value in Task { await viewModel.search(value) } }
        // [NOVO] Ao abrir a aba Buscar, foca a barra de pesquisa e abre o teclado.
        // O pequeno atraso espera a troca de aba terminar (apresentar a busca no meio da
        // transição causava loop de layout). `.task` é cancelado se o usuário sair antes.
        .task {
            try? await Task.sleep(for: .milliseconds(350))
            coordinator.isSearchPresented = true
        }
        // Ao sair da aba, desliga a busca: assim ela foca de novo na próxima vez que abrir.
        .onDisappear { coordinator.isSearchPresented = false }
    }

    /// [ViewThatFits] título e detalhe na mesma linha; se o detalhe não couber, vai para baixo.
    private func searchRow(title: String, detail: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon).foregroundStyle(MallaTheme.secondary).frame(width: 24)
                AdaptiveStack(spacing: 2) {
                    Text(title).font(.jakarta(14)).foregroundStyle(MallaTheme.primary).lineLimit(1)
                    Spacer(minLength: 8)
                    Text(detail).font(.jakarta(12)).foregroundStyle(MallaTheme.textSecondary).lineLimit(1)
                }
            }
            .padding(.horizontal, MallaTheme.margin).frame(minHeight: MallaTheme.rowHeight)
            .background(Capsule().fill(MallaTheme.card)).contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
