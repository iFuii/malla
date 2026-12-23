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
    
    var body: some View {
        VStack(spacing: MallaTheme.sectionSpacing) {
            MallaSegmentedControl(
                selection: $selectedSection,
                first: (title: "Checklist", value: .checklist),
                second: (title: "Informações", value: .information)
            )
            .padding(.horizontal, MallaTheme.margin)
            
            switch selectedSection {
            case .checklist:
                Text("Conteúdo do checklist")

            case .information:
                Text("Informações da viagem")
            }

            Spacer()
        }
        .padding(.top, 8)
        .background(MallaTheme.background.ignoresSafeArea())
        .appNavigationTitle("Detalhes da Viagem")
        .toolbar(.hidden, for: .tabBar)
    }
}

#Preview {
    NavigationStack {
        TripDetailView()
    }
}
