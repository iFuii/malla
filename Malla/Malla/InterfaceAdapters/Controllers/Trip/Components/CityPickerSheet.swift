//
//  CityPickerSheet.swift
//  Malla
//
//  Created by Julio Sampaio on 07/12/26.
//

import Foundation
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
    
    private var displayedCities: [Municipality] {
        filter(searchText)
    }
    
    var body: some View {
        NavigationStack {
            Group {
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
                        
                        if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Button("Usar \"\(searchText.trimmingCharacters(in: .whitespacesAndNewlines))\"") {
                                selectedCity = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
                                dismiss()
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(displayedCities) { city in
                        Button {
                            selectedCity = city.name
                            dismiss()
                        } label: {
                            HStack {
                                Text(city.name)
                                    .font(.jakarta(15))
                                    .foregroundStyle(MallaTheme.primary)
                                Spacer()
                                if selectedCity == city.name {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(MallaTheme.primary)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .listStyle(.plain)
                    .overlay {
                        if displayedCities.isEmpty {
                            ContentUnavailableView.search(text: searchText)
                        }
                    }
                }
            }
            .navigationTitle(uf.map { "\(title) (\($0.abbreviation))" } ?? title)
            .navigationBarTitleDisplayMode(.inline)
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Buscar cidade..."
            )
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fechar") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
