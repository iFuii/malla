//
//  CityPickerSheet.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import SwiftUI

struct CityPickerSheet: View {
    let title: String
    let uf: UFModel?
    @Binding var selectedCity: String
    let isLoading: Bool
    let errorMessage: String?
    let filter: (String) -> [Municipality]
    
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var appliedQuery = ""
    @State private var debounceTask: Task<Void, Never>?
    @FocusState private var isSearchFocused: Bool
    
    private var displayedCities: [Municipality] {
        filter(appliedQuery)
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
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled else { return }
            isSearchFocused = true
        }
        .onChange(of: searchText) { _, newValue in
            debounceTask?.cancel()
            
            if newValue.isEmpty {
                appliedQuery = ""
                return
            }
            
            debounceTask = Task {
                try? await Task.sleep(for: .milliseconds(150))
                guard !Task.isCancelled else { return }
                appliedQuery = newValue
            }
        }
        .onDisappear {
            debounceTask?.cancel()
        }
    }
    
    @ViewBuilder
    private var resultsContent: some View {
        if isLoading {
            VStack(spacing: 12) {
                ProgressView()
                Text("Carregando cidades...")
                    .font(.jakarta(14))
                    .foregroundStyle(MallaTheme.textSecondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let errorMessage {
            VStack(spacing: 16) {
                Text(errorMessage)
                    .font(.jakarta(14))
                    .foregroundStyle(MallaTheme.textSecondary)
                    .multilineTextAlignment(.center)
                
                let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    Button("Usar \"\(trimmed)\"") {
                        selectedCity = trimmed
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if displayedCities.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 28))
                    .foregroundStyle(MallaTheme.textSecondary)
                Text("Nenhuma cidade encontrada para \"\(appliedQuery)\"")
                    .font(.jakarta(14))
                    .foregroundStyle(MallaTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(displayedCities) { city in
                        Button {
                            selectedCity = city.name
                            dismiss()
                        } label: {
                            HStack {
                                Text(verbatim: city.name)
                                    .font(.jakarta(15))
                                    .foregroundStyle(MallaTheme.primary)
                                Spacer()
                                if selectedCity == city.name {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(MallaTheme.primary)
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
                .foregroundStyle(MallaTheme.primary)
            Spacer()
            Button("Fechar") { dismiss() }
                .font(.jakarta(15, weight: .medium))
                .foregroundStyle(MallaTheme.primary)
        }
    }
    
    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(MallaTheme.textSecondary)
            
            TextField("Buscar cidade...", text: $searchText)
                .font(.jakarta(15))
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled(true)
                .textContentType(.none)
                .submitLabel(.search)
                .focused($isSearchFocused)
            
            if !searchText.isEmpty {
                Button {
                    debounceTask?.cancel()
                    searchText = ""
                    appliedQuery = ""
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
