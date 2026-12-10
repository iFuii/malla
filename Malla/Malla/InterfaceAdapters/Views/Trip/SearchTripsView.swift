//
//  SearchTripsView.swift
//  Malla
//

import SwiftUI

/// Search tab displaying matching trips and luggages for the query managed by ``SearchViewModel``.
struct SearchTripsView: View {
    @State private var viewModel: SearchViewModel
    @Environment(Coordinator.self) private var coordinator

    /// Creates the search view.
    ///
    /// - Parameter viewModel: View model managing search state and results.
    init(viewModel: SearchViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        @Bindable var state = viewModel
        let trips = viewModel.trips
        let luggage = viewModel.luggage

        ScrollView {
            VStack(alignment: .leading, spacing: MallaTheme.itemSpacing) {
                if viewModel.hasNoResults {
                    if viewModel.isQueryEmpty {
                        EmptyStateView(
                            systemName: "magnifyingglass",
                            title: "Busque suas viagens e bagagens",
                            message: "Digite o destino, a origem ou o nome da bagagem."
                        )
                    } else {
                        EmptyStateView(
                            systemName: "magnifyingglass",
                            title: "Nada encontrado",
                            message: "Busque pelo destino, pela origem ou pelo nome da bagagem."
                        )
                    }
                }
                if !trips.isEmpty {
                    SectionLabel("Viagens")
                    ForEach(trips) { trip in
                        searchRow(
                            title: trip.destination,
                            detail: "\(trip.periodText) • \(trip.way.rawValue)",
                            icon: "airplane"
                        ) {
                            coordinator.push(.tripDetails(trip.id))
                        }
                    }
                }
                if !luggage.isEmpty {
                    SectionLabel("Bagagens").padding(.top, MallaTheme.itemSpacing)
                    ForEach(luggage) { bag in
                        searchRow(
                            title: bag.name,
                            detail: bag.liters.formattedLabel,
                            icon: "suitcase.rolling"
                        ) {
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
        .searchable(
            text: $state.searchText,
            isPresented: $state.isSearchPresented,
            prompt: "Viagens e bagagens"
        )
        .task(id: viewModel.searchText) {
            await viewModel.search(viewModel.searchText)
        }
        .task {
            try? await Task.sleep(for: .milliseconds(350))
            viewModel.isSearchPresented = true
        }
        .onDisappear {
            viewModel.isSearchPresented = false
        }
    }

    private func searchRow(title: String, detail: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon).foregroundStyle(MallaTheme.secondary).frame(width: 24)
                // O nome cede espaço e termina em "..." quando não cabe;
                // o detalhe mantém prioridade de layout e não é truncado antes do nome.
                Text(title)
                    .font(.jakarta(14))
                    .foregroundStyle(MallaTheme.TitleGreen)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(detail)
                    .font(.jakarta(12))
                    .foregroundStyle(MallaTheme.textSecondary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .layoutPriority(1)
            }
            .padding(.horizontal, MallaTheme.margin).frame(minHeight: MallaTheme.rowHeight)
            .background(Capsule().fill(MallaTheme.card)).contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
