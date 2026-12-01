//
//  TripListView.swift
//  Malla
//
// Created by Felipe Colares Cardoso

import SwiftUI

struct TripListView: View {

    @State private var presenter: TripListPresenter

    @Environment(Coordinator.self)
    private var coordinator

    init(presenter: TripListPresenter) {
        _presenter = State(initialValue: presenter)
    }

    var body: some View {

        ScrollView {

            VStack(alignment: .leading, spacing: 20) {

                // MARK: Header

                HStack {

                    Text("Minhas Viagens")
                        .font(.system(
                            size: 26,
                            weight: .bold,
                            design: .serif
                        ))

                    Spacer()

                    Button {
                        coordinator.push(.createTrip)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.primary)
                            .frame(width: 40, height: 40)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 16)

                // MARK: Banner

                TripBannerComponent(
                    type: .type1,
                    title: "Só leve o que importa!",
                    subtitle: "A gente cuida da lista.\nVocê aproveita o caminho."
                )

                // MARK: Trips Section

                Text("Próximas viagens")
                    .font(.system(
                        size: 18,
                        weight: .semibold,
                        design: .serif
                    ))
                    .padding(.horizontal, 16)

                if presenter.isLoading {

                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)

                } else if let error = presenter.errorMessage {

                    Text(error)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)

                } else if presenter.trips.isEmpty {

                    emptyState

                } else {

                    LazyVStack(spacing: 16) {

                        ForEach(presenter.trips) { trip in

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
        .background(Color(.systemBackground))
        .toolbar(.hidden, for: .navigationBar)
        .task {
            await presenter.loadTrips()
        }
    }

    // MARK: Empty State

    private var emptyState: some View {

        VStack(spacing: 12) {

            Image(systemName: "airplane")
                .font(.system(size: 32))
                .foregroundStyle(.secondary)

            Text("Nenhuma viagem por aqui")
                .font(.headline)

            Text("Toque em + para começar a planejar sua próxima viagem.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 30)
        .padding(.vertical, 40)
    }
}
