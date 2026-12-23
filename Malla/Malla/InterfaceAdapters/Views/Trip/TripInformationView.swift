import SwiftUI

/// Read-only details of the saved trip. The editor owns a separate draft.
struct TripInformationView: View {
    let trip: Trip
    let bags: [Luggage]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MallaTheme.sectionSpacing) {
                section("Itinerário") {
                    TripRouteCard(
                        origin: .init(city: trip.origin, uf: trip.ufOrigin),
                        destination: .init(city: trip.destination, uf: trip.ufDestination)
                    )
                }

                section("Período") {
                    // Month navigation stays available without a writable date selection.
                    RangeCalendarView(start: .constant(trip.date), end: .constant(trip.endDate))
                    valueRow("Ida e volta", value: trip.isRoundTrip ? "Sim" : "Não")
                    valueRow("Repetir Viagem", value: TripRepeatChoice(recurrence: trip.recurrence).rawValue)
                }

                section("Motivo") {
                    TripPurposeOptions(selection: trip.type)
                }

                section("Bagagem") {
                    if bags.isEmpty {
                        note("Nenhuma bagagem nesta viagem.")
                    }
                    ForEach(bags) { bag in
                        valueRow(bag.name, value: "\(bag.liters.sizeCode) • \(bag.liters.rawValue)",
                                 image: bag.liters.imageName)
                    }
                }

                section("Lembretes") {
                    if trip.reminders.isEmpty {
                        note("Nenhum lembrete nesta viagem.")
                    } else {
                        if !trip.remindersEnabled {
                            note("Os alertas estão desativados.")
                        }
                        ForEach(trip.reminders) { reminder in
                            valueRow(reminder.title, value: reminder.offset?.rawValue ?? "")
                        }
                    }
                }
            }
            .padding(.horizontal, MallaTheme.margin)
            .padding(.top, 8)
            .padding(.bottom, MallaTheme.sectionSpacing)
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(title).accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private func note(_ message: LocalizedStringKey) -> some View {
        Text(message)
            .font(.jakarta(13))
            .foregroundStyle(MallaTheme.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func valueRow(_ title: String, value: String, image: String? = nil) -> some View {
        HStack(spacing: MallaTheme.itemSpacing) {
            if let image {
                Image(image)
                    .resizable().scaledToFit().frame(width: 28, height: 28)
                    .accessibilityHidden(true)
            }
            Text(title)
                .font(.jakarta(14))
                .foregroundStyle(MallaTheme.titleNormal)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if !value.isEmpty {
                Text(value)
                    .font(.jakarta(13))
                    .foregroundStyle(MallaTheme.cardInvert)
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, MallaTheme.margin)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: MallaTheme.rowHeight, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: MallaTheme.cardRadius).fill(MallaTheme.card))
        .accessibilityElement(children: .combine)
    }
}

#Preview("Informações da viagem") {
    let bag = Luggage(id: UUID(), name: "Mala 1", liters: .l, occupation: 0)
    let id = UUID()
    let reminder = Reminder(id: UUID(), date: .now, time: .now, title: "Verificar passaporte",
                            reminderDescription: "", tripID: id, offset: .oneDay)
    let trip = Trip(id: id, name: "São Luís", date: .now, ufPicture: .ma, type: .freeTime,
                    duration: 7, ufOrigin: .sp, ufDestination: .ma, origin: "São Paulo",
                    destination: "São Luís", luggageIDs: [bag.id], reminders: [reminder])
    TripInformationView(trip: trip, bags: [bag])
        .background(MallaTheme.background)
}
