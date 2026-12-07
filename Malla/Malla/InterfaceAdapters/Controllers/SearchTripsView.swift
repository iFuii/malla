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
                if trips.isEmpty && luggage.isEmpty && !query.isEmpty {
                    EmptyStateView(systemName: "magnifyingglass", title: "Nada encontrado",
                                   message: "Busque pelo destino, pela origem ou pelo nome da bagagem.")
                }
                if !trips.isEmpty {
                    SectionLabel("Viagens")
                    ForEach(trips) { trip in
                        searchRow(title: trip.destination, detail: "\(trip.periodText) • \(trip.leg.rawValue)", icon: "airplane") {
                            coordinator.currentTab = .trip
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
        }
        .background(MallaTheme.background.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .toolbarBackground(MallaTheme.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .task { await viewModel.search(coordinator.searchText) }
        .onChange(of: coordinator.searchText) { _, value in Task { await viewModel.search(value) } }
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
