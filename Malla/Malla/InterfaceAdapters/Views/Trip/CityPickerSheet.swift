//
//  CityPickerSheet.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import SwiftUI

/// Modal sheet allowing the user to search and select a Brazilian municipality.
///
/// Conforms to Apple Human Interface Guidelines for searchable sheets by using a native
/// `NavigationStack`, semantic `.cancellationAction` toolbar placement, an initially unfocused
/// system `.searchable` bar, resizable detents, and `ContentUnavailableView` states while
/// delegating debouncing and filtering to ``CitySearchViewModel``.
struct CityPickerSheet: View {
    let title: String
    let uf: UFModel?
    @Binding var selectedCity: String
    @State private var viewModel: CitySearchViewModel
    
    @Environment(\.dismiss) private var dismiss
    @State private var selectedDetent: PresentationDetent = .large
    
    /// Creates the city picker sheet.
    ///
    /// - Parameters:
    ///   - title: Navigation title shown at the top of the sheet.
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
    
    private var navigationTitleText: String {
        uf.map { "\(title) (\($0.abbreviation))" } ?? title
    }
    
    var body: some View {
        @Bindable var state = viewModel
        
        NavigationStack {
            resultsContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(MallaTheme.background)
                .navigationTitle(navigationTitleText)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar", role: .cancel) {
                            dismiss()
                        }
                    }
                }
                .searchable(
                    text: $state.query,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Buscar cidade..."
                )
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled(true)
                .transaction { $0.animation = nil }
        }
        .tint(MallaTheme.titleNormal)
        .presentationBackground(MallaTheme.background)
        .presentationDetents([.medium, .large], selection: $selectedDetent)
        .presentationDragIndicator(.visible)
        .presentationContentInteraction(.scrolls)
        .task {
            if !viewModel.hasLoadedCities {
                await viewModel.loadCities(for: uf)
            }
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
        } else if let errorMessage = viewModel.errorMessage {
            ContentUnavailableView {
                Label("Não foi possível carregar", systemImage: "wifi.exclamationmark")
            } description: {
                Text(errorMessage)
            } actions: {
                if !viewModel.trimmedQuery.isEmpty {
                    Button("Usar \"\(viewModel.trimmedQuery)\"") {
                        selectedCity = viewModel.trimmedQuery
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        } else if viewModel.results.isEmpty {
            if viewModel.trimmedQuery.isEmpty {
                ContentUnavailableView(
                    "Nenhuma cidade disponível",
                    systemImage: "mappin.slash",
                    description: Text("Selecione outro estado para listar os municípios.")
                )
            } else {
                ContentUnavailableView.search(text: viewModel.trimmedQuery)
            }
        } else {
            citiesList
        }
    }
    
    private var citiesList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(viewModel.results) { city in
                    cityRow(for: city)
                    
                    Divider()
                        .padding(.leading, MallaTheme.margin)
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }
    
    private func cityRow(for city: Municipality) -> some View {
        let isSelected = selectedCity == city.name
        
        return Button {
            selectedCity = city.name
            dismiss()
        } label: {
            HStack {
                Text(verbatim: city.name)
                    .font(.jakarta(15))
                    .foregroundStyle(MallaTheme.titleNormal)
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(MallaTheme.titleNormal)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, MallaTheme.margin)
            .frame(minHeight: 46)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
