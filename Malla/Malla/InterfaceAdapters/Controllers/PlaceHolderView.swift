//
//  PlaceHolderView.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//

import SwiftUI

struct PlaceholderView: View {

    let title: String
    let description: String

    var body: some View {

        VStack(spacing: 16) {

            Image(systemName: "hammer")
                .font(.system(size: 32))
                .foregroundStyle(.secondary)

            Text(title)
                .font(.title2.bold())

            Text(description)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
