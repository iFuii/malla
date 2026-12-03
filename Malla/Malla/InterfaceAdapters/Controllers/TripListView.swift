//
//  TripListView.swift
//  Malla
//
// Created by Felipe Colares Cardoso

import SwiftUI

struct TripListView: View {

    @State private var presenter: TripListPresenter

    /// Filtro por motivo. Estado puramente visual: apenas filtra o que o presenter já entregou.
    @State private var typeFilter: TripType?

    @Environment(Coordinator.self)
    private var coordinator

    init(presenter: TripListPresenter) {
        _presenter = State(initialValue: presenter)
    }

    private var filteredTrips: [Trip] {
        guard let typeFilter else { return presenter.trips }
        return presenter.trips.filter { $0.type == typeFilter }
    }

    var body: some View {

        ScrollView {

            VStack(alignment: .leading, spacing: 20) {

                // MARK: Header

                ScreenHeader(title: "Minhas Viagens") {

                    Menu {
                        Picker("Motivo", selection: $typeFilter) {
                            Text("Todas").tag(TripType?.none)
                            Text(TripType.freeTime.rawValue).tag(TripType?.some(.freeTime))
                            Text(TripType.work.rawValue).tag(TripType?.some(.work))
                        }
                    } label: {
                        CircleIconButton(systemName: "line.3.horizontal.decrease")
                    }
                    .accessibilityLabel("Filtrar por motivo")

                    Button {
                        coordinator.push(.createTrip)
                    } label: {
                        CircleIconButton(systemName: "plus")
                    }
                    .accessibilityLabel("Planejar viagem")
                }
                .padding(.horizontal, MallaTheme.margin)

                // MARK: Banner

                TripBannerComponent(
                    type: .type1,
                    title: "Só leve o que importa!",
                    subtitle: "A gente cuida da lista.\nVocê aproveita o caminho."
                )

                // MARK: Trips Section

                SectionLabel("Próximas viagens")
                    .padding(.horizontal, MallaTheme.margin)

                if presenter.isLoading {

                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)

                } else if let error = presenter.errorMessage {

                    Text(error)
                        .font(.jakarta(14))
                        .foregroundStyle(MallaTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)

                } else if filteredTrips.isEmpty {

                    emptyState

                } else {

                    LazyVStack(spacing: 16) {

                        ForEach(filteredTrips) { trip in

                            Button {
                                coordinator.push(.tripDetails(trip.id))
                            } label: {

                                CardTripComponent(
                                    ufModel: trip.ufDestination,
                                    typeTrip: trip.type,
                                    way: .goWay,
                                    title: trip.ufDestination,
                                    interval: trip.date.formatted(
                                        date: .abbreviated,
                                        time: .omitted
                                    ) + " • \(trip.duration) dias"
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.vertical, 16)
        }
        .background(MallaTheme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .task {
            await presenter.loadTrips()
        }
    }

    // MARK: Empty State

    @ViewBuilder
    private var emptyState: some View {

        if typeFilter != nil {

            EmptyStateView(
                systemName: "line.3.horizontal.decrease",
                title: "Nenhuma viagem neste filtro",
                message: "Escolha outro motivo para ver suas viagens."
            )

        } else {

            EmptyStateView(
                systemName: "airplane",
                title: "Sua próxima viagem começa aqui!",
                message: "Adicione uma viagem para organizar seu destino, datas, bagagens e tudo o que precisa levar."
            )
        }
    }
}
