//
//  TripDetailView.swift
//  Malla
//
//  Created by Pedro Canute on 22/12/26.
//
import SwiftUI

/// Displays trip details with a segmented control that switches
/// between the luggage checklist and trip information.
///
/// Manages the selected section and the shared navigation interface.

struct TripDetailView: View {
    
    private enum TripDetailSection: Equatable {
        case checklist
        case information
    }
    
    @State private var selectedSection: TripDetailSection = .checklist
    @State private var checklistViewModel: ChecklistViewModel
    
    init(checklistViewModel: ChecklistViewModel) {
        _checklistViewModel = State(initialValue: checklistViewModel)
    }
    
    var body: some View {
        VStack(spacing: MallaTheme.sectionSpacing) {
            MallaSegmentedControl(
                selection: $selectedSection,
                first: (title: "Checklist", value: .checklist),
                second: (title: "Informações", value: .information)
            )
            .padding(.horizontal, MallaTheme.margin)
            .disabled(checklistViewModel.isEditing)
            
            switch selectedSection {
            case .checklist:
                ChecklistView(viewModel: checklistViewModel)

            case .information:
                Text("Informações da viagem")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.top, 8)
        .background(MallaTheme.background.ignoresSafeArea())
        .appNavigationTitle("Detalhes da Viagem")
        .navigationBarBackButtonHidden(checklistViewModel.isEditing)
        .toolbar(.hidden, for: .tabBar)
        .task {
            await checklistViewModel.load()
        }
    }
}
