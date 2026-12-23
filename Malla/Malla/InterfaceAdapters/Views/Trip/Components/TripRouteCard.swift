import SwiftUI

/// The same itinerary card serves both trip planning and the saved trip.
/// Without a selection handler the card contains only readable values.
struct TripRouteCard: View {
    struct Location {
        let city: String
        let uf: UFModel?
        var isLoading = false
    }

    enum Field: Identifiable {
        case originUF, destinationUF, originCity, destinationCity

        var id: Self { self }
    }

    let origin: Location
    let destination: Location
    var onSelect: ((Field) -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            row(origin, title: "Origem", way: .goWay, stateField: .originUF, cityField: .originCity)
            row(destination, title: "Destino", way: .returnWay, stateField: .destinationUF, cityField: .destinationCity)
        }
        .padding(MallaTheme.margin)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: MallaTheme.cardRadius).fill(MallaTheme.primary))
    }

    private func row(_ location: Location, title: String, way: WayTypeModel,
                     stateField: Field, cityField: Field) -> some View {
        HStack(alignment: .bottom, spacing: 12) {
            if let onSelect {
                Button { onSelect(stateField) } label: { stateLabel(location) }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Estado de \(title.lowercased())")
                    .accessibilityValue(location.uf?.rawValue ?? "não escolhido")
                Button { onSelect(cityField) } label: { cityLabel(location, title: title) }
                    .buttonStyle(.plain)
                    .disabled(location.uf == nil)
            } else {
                stateLabel(location)
                    .accessibilityLabel(location.uf?.rawValue ?? "Estado não informado")
                cityLabel(location, title: title)
            }
            Text(way.rawValue)
                .font(.jakarta(12))
                .foregroundStyle(MallaTheme.sage)
                .lineLimit(1)
                .padding(.bottom, 4)
                .accessibilityLabel("Trecho de \(way.rawValue.lowercased())")
        }
    }

    private func stateLabel(_ location: Location) -> some View {
        HStack(spacing: 4) {
            Text(location.uf?.abbreviation ?? "UF")
                .font(.jakarta(14, weight: .semibold))
                .foregroundStyle(location.uf == nil ? MallaTheme.tertiary.opacity(0.9) : MallaTheme.tertiary)
                .lineLimit(1)
            if onSelect != nil {
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(MallaTheme.tertiary)
            }
        }
        .padding(.horizontal, 10)
        .frame(minWidth: 56, minHeight: 44)
        .background(RoundedRectangle(cornerRadius: MallaTheme.fieldRadius).fill(Color.white.opacity(0.12)))
        .contentShape(Rectangle())
    }

    private func cityLabel(_ location: Location, title: String) -> some View {
        let placeholder = location.uf == nil ? "Selecione a UF" : "Selecionar cidade"
        let fallback = onSelect == nil ? (location.uf?.rawValue ?? "Não informada") : placeholder
        return VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.serif(14)).foregroundStyle(MallaTheme.sage)
            HStack(spacing: 6) {
                Text(location.city.isEmpty ? fallback : location.city)
                    .font(.jakarta(15))
                    .foregroundStyle(location.city.isEmpty && onSelect != nil ? Color.white.opacity(0.5) : Color.white)
                    .lineLimit(onSelect == nil ? nil : 1)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                if location.isLoading {
                    ProgressView().tint(.white).scaleEffect(0.75)
                } else if onSelect != nil && location.uf != nil {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(MallaTheme.sage)
                }
            }
            Rectangle().fill(MallaTheme.sage.opacity(0.5)).frame(height: 1)
        }
        .frame(minWidth: 120, maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}
