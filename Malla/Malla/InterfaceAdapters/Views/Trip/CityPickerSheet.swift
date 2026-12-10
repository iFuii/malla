//
//  CityPickerSheet.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import SwiftUI

/// Modal sheet allowing the user to search and select a Brazilian municipality.
///
/// Debouncing, loading, and accent-insensitive filtering are delegated to ``CitySearchViewModel``;
/// this view only renders ready state and returns the chosen city name via ``selectedCity``.
struct CityPickerSheet: View {
    let title: String
    let uf: UFModel?
    @Binding var selectedCity: String
    @State private var viewModel: CitySearchViewModel

    @Environment(\.dismiss) private var dismiss
    @FocusState private var isSearchFocused: Bool

    /// Creates the city picker sheet.
    ///
    /// - Parameters:
    ///   - title: Header title shown at the top of the sheet.
    ///   - uf: Selected Brazilian state whose municipalities should be listed.
    ///   - selectedCity: Binding updated when the user chooses a city.
    ///   - viewModel: View model handling city loading and debounced filtering.
    init(
        title: String,
        uf: UFModel?,
        selectedCity: Binding<String>,
        viewModel: CitySearchViewModel
    ) {
        self.title = title
        self.uf = uf
        self._selectedCity = selectedCity
        self._viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, MallaTheme.margin)
                .padding(.top, 16)
                .padding(.bottom, 10)

            searchBar
                .padding(.horizontal, MallaTheme.margin)
                .padding(.bottom, 10)

            Divider()

            resultsContent
                .transaction { $0.animation = nil }
        }
        .background(MallaTheme.background.ignoresSafeArea())
        .presentationBackground(MallaTheme.background)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .task {
            if !viewModel.hasLoadedCities {
                await viewModel.loadCities(for: uf)
            }
        }
        .task {
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled else { return }
            isSearchFocused = true
        }
        .onDisappear {
            viewModel.cancelPendingTasks()
        }
    }

    @ViewBuilder
    private var resultsContent: some View {
        if viewModel.isLoading {
            VStack(spacing: 12) {
                ProgressView()
                Text("Carregando cidades...")
                    .font(.jakarta(14))
                    .foregroundStyle(MallaTheme.titleNormal)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let errorMessage = viewModel.errorMessage {
            VStack(spacing: 16) {
                Text(errorMessage)
                    .font(.jakarta(14))
                    .foregroundStyle(MallaTheme.titleNormal)
                    .multilineTextAlignment(.center)

                if !viewModel.trimmedQuery.isEmpty {
                    Button("Usar \"\(viewModel.trimmedQuery)\"") {
                        selectedCity = viewModel.trimmedQuery
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if viewModel.results.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 28))
                    .foregroundStyle(MallaTheme.titleNormal)
                Text("Nenhuma cidade encontrada para \"\(viewModel.trimmedQuery)\"")
                    .font(.jakarta(14))
                    .foregroundStyle(MallaTheme.titleNormal)
                    .multilineTextAlignment(.center)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(viewModel.results) { city in
                        Button {
                            selectedCity = city.name
                            dismiss()
                        } label: {
                            HStack {
                                Text(verbatim: city.name)
                                    .font(.jakarta(15))
                                    .foregroundStyle(MallaTheme.titleNormal)
                                Spacer()
                                if selectedCity == city.name {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(MallaTheme.titleNormal)
                                }
                            }
                            .padding(.horizontal, MallaTheme.margin)
                            .frame(minHeight: 46)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        Divider()
                            .padding(.leading, MallaTheme.margin)
                    }
                }
            }
            .scrollDismissesKeyboard(.immediately)
        }
    }

    private var header: some View {
        HStack {
            Text(uf.map { "\(title) (\($0.abbreviation))" } ?? title)
                .font(.jakarta(17, weight: .bold))
                .foregroundStyle(MallaTheme.titleNormal)
            Spacer()
            Button("Fechar") { dismiss() }
                .font(.jakarta(15, weight: .medium))
                .foregroundStyle(MallaTheme.titleNormal)
        }
    }

    @ViewBuilder
    private var searchBar: some View {
        @Bindable var state = viewModel

        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(MallaTheme.textSecondary)

            TextField("Buscar cidade...", text: $state.query)
                .font(.jakarta(15))
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled(true)
                .textContentType(.none)
                .submitLabel(.search)
                .focused($isSearchFocused)

            if viewModel.hasQuery {
                Button {
                    viewModel.clearQuery()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(MallaTheme.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 40)
        .background(
            RoundedRectangle(cornerRadius: MallaTheme.fieldRadius)
                .fill(MallaTheme.card)
        )
    }
}
