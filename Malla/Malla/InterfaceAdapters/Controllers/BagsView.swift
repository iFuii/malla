//
//  BagsView.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 30/11/26.
//

import SwiftUI

struct BagsView: View {

    var body: some View {

        ScrollView {

            VStack(alignment: .leading, spacing: 20) {

                // Header

                HStack {

                    Text("Minhas Bagagens")
                        .font(.system(
                            size: 26,
                            weight: .bold,
                            design: .serif
                        ))

                    Spacer()

                    Button {
                        // TODO: open baggage creatiion tab.
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.primary)
                            .frame(width: 40, height: 40)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(Circle())
                    }
                }

                // TODO:
                // insert bags banner.
                // insert registered baggages
                // insert BaggageCardComponent.
                // implement empty state.
                // Connect to baggage presenter.
            }
            .padding(16)
        }
        .background(Color(.systemBackground))
        .toolbar(.hidden, for: .navigationBar)
    }
}
