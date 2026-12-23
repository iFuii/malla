//
//  Trip.swift
//  Malla
//
//  Created by Julio Sampaio on 27/11/26.
//

import Foundation

/// A user trip (the **Entities** layer: only `Foundation`, no SwiftUI/SwiftData).
///
/// [CHANGED] The checklist left this entity. `items`, `returnItems`, `activeItems` and
/// `closeOutboundList()` were removed: the items are now rows in ``TripItemModel``, owned by
/// ``TripItemsRepository``, so the checklist screen no longer loads the whole trip to show them.
///
/// [CHANGED] `leg` was removed with them. The leg is no longer a property of the trip: it is
/// derived from the checklist itself (the trip is on the return leg once it has return items), and
/// that derivation belongs to the checklist view model, which is the only place that needs it.
nonisolated struct Trip: Identifiable, Equatable, Sendable {

    let id: UUID
    var name: String
    var date: Date
    var ufPicture: UFModel
    var type: TripType
    var duration: Int
    var recurrence: RecurrenceModel?
    var ufOrigin: UFModel
    var ufDestination: UFModel
    var origin: String
    var destination: String

    /// Identifiers of the luggages chosen for this trip.
    var luggageIDs: [UUID]
    /// Reminders filled in the planning form (saved together with the trip).
    var reminders: [Reminder]
    /// Whether the trip has been completed (the "Concluídas" tab).
    var isReturnCompleted: Bool
    /// Whether the trip has a return leg (`true`) or is outbound only (`false`).
    var isRoundTrip: Bool
    /// Whether the user explicitly completed the packing checklist,
    /// even when some items remain unchecked.
    var isChecklistManuallyCompleted: Bool
    
    init(
        id: UUID = UUID(),
        name: String,
        date: Date,
        ufPicture: UFModel,
        type: TripType,
        duration: Int,
        recurrence: RecurrenceModel? = nil,
        ufOrigin: UFModel,
        ufDestination: UFModel,
        origin: String,
        destination: String,
        luggageIDs: [UUID] = [],
        reminders: [Reminder] = [],
        isReturnCompleted: Bool = false,
        isRoundTrip: Bool = true,
        isChecklistManuallyCompleted: Bool = false
    ) {
        self.id = id
        self.name = name
        self.date = date
        self.ufPicture = ufPicture
        self.type = type
        self.duration = duration
        self.recurrence = recurrence
        self.ufOrigin = ufOrigin
        self.ufDestination = ufDestination
        self.origin = origin
        self.destination = destination
        self.luggageIDs = luggageIDs
        self.reminders = reminders
        self.isReturnCompleted = isReturnCompleted
        self.isRoundTrip = isRoundTrip
        self.isChecklistManuallyCompleted = isChecklistManuallyCompleted
    }

    // MARK: Trip rules

    /// The trip type shown on the card: "Ida" or "Ida e volta".
    ///
    /// Different from the checklist leg, which is derived from the items and lives in the
    /// checklist view model.
    var way: WayTypeModel { isRoundTrip ? .roundTrip : .goWay }

    var endDate: Date {
        Calendar.current.date(byAdding: .day, value: max(duration - 1, 0), to: date) ?? date
    }

    var nights: Int { max(duration - 1, 0) }
}
