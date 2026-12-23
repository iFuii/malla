//
//  CardTripComponent.swift
//  Malla
//
//  Created by Leonardo Gonçalves da Silva on 27/11/26.
//
import SwiftUI

/// Visual card displaying a trip summary with state photo background, purpose/direction badges,
/// destination, travel period and checklist completion independent of the trip status.
struct CardTripComponent: View {
    @Environment(\.colorScheme) private var colorScheme

    let ufModel: UFModel
    let typeTrip: TripType
    /// Shows the planned itinerary ("Ida" or "Ida e volta") or "Concluída" for a completed trip.
    let legLabel: String
    let title: UFModel
    let interval: String
    var heading: String? = nil
    var isChecklistCompleted = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            badges
                .padding(10)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .background { UFPhotoBackground(uf: ufModel) }
                .clipped()

            VStack(alignment: .leading, spacing: 2) {
                Text(heading ?? title.rawValue)
                    .font(.serif(20))
                    .foregroundStyle(.white)
                    .lineLimit(2)

                if isChecklistCompleted {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) {
                            period
                            Spacer(minLength: 0)
                            completionBadge
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            period
                            completionBadge
                        }
                    }
                } else {
                    period
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(MallaTheme.primary)
        }
        .frame(maxWidth: .infinity, minHeight: 170)
        .clipShape(RoundedRectangle(cornerRadius: MallaTheme.cardRadius, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(heading ?? title.rawValue), \(interval), \(typeTrip.rawValue), \(legLabel.lowercased())")
        .accessibilityValue(isChecklistCompleted ? "Lista concluída" : "")
    }

    private var period: some View {
        Text(interval)
            .font(.jakarta(13))
            .foregroundStyle(colorScheme == .dark ? MallaTheme.titleNormal : MallaTheme.sage)
    }

    private var completionBadge: some View {
        HStack(spacing: 5) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 16, weight: .semibold))
            Text("Lista concluída")
                .font(.jakarta(12, weight: .semibold))
        }
        .foregroundStyle(MallaTheme.DarkGreen)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(MallaTheme.sage, in: Capsule())
    }

    /// Trip purpose and direction badges arranged side by side when space allows, or stacked vertically.
    private var badges: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { typeBadge; wayBadge }
            VStack(alignment: .trailing, spacing: 6) { typeBadge; wayBadge }
        }
    }

    private var typeBadge: some View {
        badge(typeTrip.rawValue, foreground: .white, background: MallaTheme.greenAny)
    }

    private var wayBadge: some View {
        badge(legLabel, foreground: MallaTheme.primary, background: .white)
    }

    private func badge(_ text: String, foreground: Color, background: Color) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(foreground)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(Capsule().fill(background))
    }
}

#Preview {
    ScrollView {
        VStack(spacing: 16) {
            CardTripComponent(ufModel: .ma, typeTrip: .freeTime, legLabel: "Ida", title: .ma,
                              interval: "12–18 dez.", heading: "São Luís", isChecklistCompleted: true)
            CardTripComponent(ufModel: .ac, typeTrip: .work, legLabel: "Ida e volta", title: .ac,
                              interval: "12–18 dez.")
            CardTripComponent(ufModel: .sp, typeTrip: .freeTime, legLabel: "Concluída", title: .sp,
                              interval: "12–18 dez.")
            // Sem foto no catálogo → degradê.
            CardTripComponent(ufModel: .rr, typeTrip: .work, legLabel: "Ida", title: .rr,
                              interval: "12–18 dez.")
        }
        .padding()
    }
    .background(MallaTheme.background)
}
