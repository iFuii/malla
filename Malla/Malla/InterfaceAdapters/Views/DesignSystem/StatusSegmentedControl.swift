//
//  StatusSegmentedControl.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 03/12/26.
//
//  Controle segmentado de duas opções ("A fazer" e "Feitas").
//

import SwiftUI

/// Animated two-segment control toggling between active ("A fazer") and completed ("Feitas") trips.
struct StatusSegmentedControl: View {

    /// Binding indicating whether completed trips (`true`) or upcoming trips (`false`) are active.
    @Binding var showsDone: Bool
    

    var body: some View {
        MallaSegmentedControl(
            selection: $showsDone,
            first: (title: "A fazer", value: false),
            second: (title: "Feitas", value: true)
        )
    }
}
