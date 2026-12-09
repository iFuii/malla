//
//  SectionLabel.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 03/12/26.
//  Título de seção.
//

import SwiftUI

struct SectionLabel: View {

    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.serif(20))
            .foregroundStyle(MallaTheme.secondary)
    }
} 
