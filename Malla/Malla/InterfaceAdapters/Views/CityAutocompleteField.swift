////
////  CityAutocompleteField.swift
////  Malla
////
////  Created by Julio Sampaio on 08/12/26.
////
//
//
//import SwiftUI
//
//struct CityAutocompleteField: View {
//    let title: String
//    let placeholder: String
//    @Binding var text: String
//    let suggestions: [Municipality]
//    let isLoading: Bool
//    let isDisabled: Bool
//    let errorMessage: String?
//    
//    @State private var draftText = ""
//    @State private var syncTask: Task<Void, Never>?
//    @FocusState private var isFocused: Bool
//    
//    private var shouldShowSuggestions: Bool {
//        isFocused && !isDisabled && !suggestions.isEmpty && !exactMatchSelected
//    }
//    
//    private var exactMatchSelected: Bool {
//        guard suggestions.count == 1 else { return false }
//        let trimmed = draftText.trimmingCharacters(in: .whitespacesAndNewlines)
//        return suggestions[0].name.compare(
//            trimmed,
//            options: [.caseInsensitive, .diacriticInsensitive]
//        ) == .orderedSame
//    }
//    
//    var body: some View {
//        VStack(alignment: .leading, spacing: 6) {
//            Text(title)
//                .font(.subheadline.weight(.medium))
//            
//            HStack(spacing: 8) {
//                TextField(placeholder, text: $draftText)
//                    .textInputAutocapitalization(.words)
//                    .autocorrectionDisabled(true)
//                    .focused($isFocused)
//                    .disabled(isDisabled)
//                    .onChange(of: draftText) { _, newValue in
//                        syncTask?.cancel()
//                        syncTask = Task {
//                            try? await Task.sleep(for: .milliseconds(150))
//                            guard !Task.isCancelled else { return }
//                            if text != newValue {
//                                text = newValue
//                            }
//                        }
//                    }
//                
//                if isLoading {
//                    ProgressView()
//                        .controlSize(.small)
//                } else if !draftText.isEmpty && !isDisabled {
//                    Button(action: clearInput) {
//                        Image(systemName: "xmark.circle.fill")
//                            .foregroundStyle(.secondary)
//                    }
//                    .buttonStyle(.plain)
//                }
//            }
//            .overlay(alignment: .topLeading) {
//                if shouldShowSuggestions {
//                    suggestionsList
//                        .offset(y: 48)
//                }
//            }
//            .zIndex(shouldShowSuggestions ? 10 : 0)
//            .padding(.horizontal, 12)
//            .padding(.vertical, 10)
//            .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
//            
//            if let errorMessage {
//                Text(errorMessage)
//                    .font(.caption)
//                    .foregroundStyle(.orange)
//            }
//            
//        }
//        .onAppear {
//            draftText = text
//        }
//        .onChange(of: text) { _, newValue in
//            if draftText != newValue {
//                draftText = newValue
//            }
//        }
//    }
//    
//    @ViewBuilder
//    private var suggestionsList: some View {
//        ScrollView {
//            LazyVStack(alignment: .leading, spacing: 0) {
//                ForEach(Array(suggestions.enumerated()), id: \.offset) { index, city in
//                    Button(action: { selectCity(city) }) {
//                        Text(verbatim: city.name)
//                            .frame(maxWidth: .infinity, alignment: .leading)
//                            .padding(.horizontal, 12)
//                            .padding(.vertical, 10)
//                            .contentShape(Rectangle())
//                    }
//                    .buttonStyle(.plain)
//                    
//                    if index < suggestions.count - 1 {
//                        Divider()
//                    }
//                }
//            }
//        }
//        .frame(maxHeight: 180)
//        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 10))
//        .overlay(
//            RoundedRectangle(cornerRadius: 10)
//                .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
//        )
//        .transaction { $0.animation = nil }
//    }
//    
//    private func selectCity(_ city: Municipality) {
//        syncTask?.cancel()
//        draftText = city.name
//        text = city.name
//        isFocused = false
//    }
//    
//    private func clearInput() {
//        syncTask?.cancel()
//        draftText = ""
//        text = ""
//    }
//}
