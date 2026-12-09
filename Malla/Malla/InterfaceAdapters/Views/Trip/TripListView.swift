//
//  TripListView.swift
//  Malla
//
// Created by Felipe Colares Cardoso

import SwiftUI
import TipKit

/// Tela "Minhas Viagens".
///
/// [ALTERADO] Mesma tela do Felipe, agora com o visual aprovado e separação View × ViewModel:
/// - A View só desenha e repassa intenções. Carregar, filtrar (motivo / "A fazer" × "Feitas") e
///   excluir é do `TripListViewModel` (antes `TripListPresenter`).
/// - `List` no lugar de `ScrollView + LazyVStack` para habilitar swipe (editar/excluir).
/// - O card é o `CardTripComponent` do Leonardo, alimentado com `trip.ufPicture` (foto do estado
///   de destino) e com a cidade de destino como título.
/// - Atualiza ao voltar de qualquer tela empilhada (`tripPath.count == 0`) para refletir
///   viagem criada/editada/concluída.
struct TripListView: View {
    @State private var viewModel: TripListViewModel
    @Environment(Coordinator.self) private var coordinator
    @State private var tripToDelete: Trip?
    private let newTripTip = NewTripTip()

    init(viewModel: TripListViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        @Bindable var state = viewModel

        List {
            ScreenHeader(title: "Minhas Viagens") {
                Menu {
                    Picker("Motivo", selection: $state.typeFilter) {
                        Text("Todas").tag(TripType?.none)
                        ForEach(TripType.allCases) { Text($0.rawValue).tag(TripType?.some($0)) }
                    }
                } label: { CircleIconButton(systemName: "line.3.horizontal.decrease") }
                    .accessibilityLabel("Filtrar por motivo")
                Button {
                    newTripTip.invalidate(reason: .actionPerformed)
                    coordinator.push(.createTrip)
                } label: { CircleIconButton(systemName: "plus") }
                    .accessibilityLabel("Planejar viagem")
                    .popoverTip(newTripTip, arrowEdge: .top)
                    .tipViewStyle(AppTipStyle())
            }
            .buttonStyle(.plain)
            .plainRow(bottom: MallaTheme.sectionSpacing)

            Banner(title: "Só leve o que\nimporta!", subtitle: "A gente cuida da lista.\nVocê aproveita o caminho.",
                   imageName: LitersModel.m.imageName, color: MallaTheme.tertiaryCard)
                .plainRow(bottom: MallaTheme.sectionSpacing)

            StatusSegmentedControl(showsDone: $state.showsDone)
                .plainRow(bottom: MallaTheme.sectionSpacing)

            if viewModel.isLoading && viewModel.trips.isEmpty {
                ProgressView().frame(maxWidth: .infinity).plainRow(bottom: 0)
            } else if viewModel.filteredTrips.isEmpty {
                emptyState.plainRow(bottom: 0)
            } else {
                ForEach(viewModel.filteredTrips) { trip in
                    Button { coordinator.push(.tripDetails(trip.id)) } label: {
                        CardTripComponent(
                            ufModel: trip.ufPicture,
                            typeTrip: trip.type,
                            way: trip.way,   // [ALTERADO] "Ida" ou "Ida e volta" (antes: trip.leg)
                            title: trip.ufDestination,
                            interval: trip.periodText,
                            heading: trip.destination
                        )
                    }
                    .buttonStyle(.plain)
                    .plainRow(bottom: MallaTheme.itemSpacing)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) { tripToDelete = trip } label: {
                            Image.swipeIcon("trash", color: .systemRed)
                        }
                        .tint(.clear)

                        Button { coordinator.push(.editTrip(trip.id)) } label: {
                            Image.swipeIcon("pencil", color: .titleNormal)
                        }
                        .tint(.clear)
                    }
                    .contextMenu {
                        Button { coordinator.push(.editTrip(trip.id)) } label: { Label("Editar", systemImage: "pencil") }
                        Button(role: .destructive) { tripToDelete = trip } label: { Label("Excluir", systemImage: "trash") }
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(MallaTheme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .task { await viewModel.loadTrips() }
        .onChange(of: coordinator.tripPath.count) { _, count in
            if count == 0 { Task { await viewModel.loadTrips() } }
        }
        .alert("Excluir viagem?", isPresented: Binding(get: { tripToDelete != nil }, set: { if !$0 { tripToDelete = nil } }), presenting: tripToDelete) { trip in
            Button("Excluir", role: .destructive) { Task { await viewModel.delete(trip) } }
            Button("Cancelar", role: .cancel) { }
        } message: { trip in
            Text("A viagem para \(trip.destination) será removida.")
        }
    }

    // MARK: Empty State

    @ViewBuilder
    private var emptyState: some View {
        if let error = viewModel.errorMessage {
            EmptyStateView(systemName: "exclamationmark.triangle", title: "Algo deu errado", message: error)
        } else if viewModel.showsDone {
            EmptyStateView(systemName: "checkmark.circle", title: "Nenhuma viagem concluída",
                           message: "As viagens com a lista de volta concluída aparecem aqui.")
        } else if viewModel.typeFilter != nil {
            EmptyStateView(systemName: "line.3.horizontal.decrease", title: "Nenhuma viagem neste filtro",
                           message: "Escolha outro motivo para ver suas viagens.")
        } else {
            EmptyStateView(systemName: "airplane", title: "Sua próxima viagem começa aqui!",
                           message: "Adicione uma viagem para organizar seu destino, datas, bagagens e tudo o que precisa levar.")
        }
    }
}

private extension View {
    /// Linha de `List` sem separador/fundo, com a margem padrão do design.
    func plainRow(bottom: CGFloat) -> some View {
        listRowInsets(EdgeInsets(top: 0, leading: MallaTheme.margin, bottom: bottom, trailing: MallaTheme.margin))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }
}
private extension Image {
    /// Ícone de swipe action colorido, sem o fundo circular do sistema.
    static func swipeIcon(_ name: String, color: UIColor) -> Image {
        let config = UIImage.SymbolConfiguration(pointSize: 26, weight: .semibold)
        let uiImage = UIImage(systemName: name, withConfiguration: config)!
            .withTintColor(color, renderingMode: .alwaysOriginal)
        return Image(uiImage: uiImage)
    }
}
 
