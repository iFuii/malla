//
//  TripModel.swift
//  Malla
//
//  Created by Pedro Monge Silveira on 27/11/26.
//

import Foundation
import SwiftData

/// The SwiftData model of a trip.
///
/// [CHANGED] `checklistData` and `returnChecklistData` are gone. The checklist used to be a JSON
/// blob inside this table only because ``TripItemModel`` had no checked state and no notion of
/// outbound/return; both now exist, so the items live where they belong.
///
/// Nothing was added here: the leg of the checklist is derived from the items, so this table does
/// not need a flag for it.
@Model
final class TripModel {

    var id: UUID
    var name: String
    var date: Date
    var UFPicture: UFModel
    var type: TripType
    var luggage: [UUID]?

    @Relationship(deleteRule: .cascade, inverse: \ReminderModel.trip)
    var reminders: [ReminderModel]? = []

    var duration: Int
    var recurrence: RecurrenceModel?
    var ufOrigin: UFModel
    var ufDestination: UFModel
    var origin: String
    var destination: String

    // Optional with a `nil` default: SwiftData performs a lightweight migration on existing
    // stores and older records read as the fallback in `makeEntity(from:)`.
    var isReturnCompleted: Bool? = nil
    /// `true` = ida e volta; `false` = somente ida. `nil` in old stores reads as `true`.
    var isRoundTrip: Bool? = nil
    /// Explicit checklist completion. Older records may have no value.
    var isChecklistManuallyCompleted: Bool? = nil
    /// Identifies which legacy checklist supplies the unified checklist.
    /// A nil value indicates that the legacy source has not been resolved yet.
    var usesLegacyReturnItems: Bool? = nil
    /// Catalog suggestions removed by the user, including extras from previous trip types.
    var excludedChecklistIDs: [String]? = nil

    init(
        id: UUID,
        name: String,
        date: Date,
        UFPicture: UFModel,
        type: TripType,
        luggage: [UUID]? = nil,
        reminders: [ReminderModel]? = nil,
        duration: Int,
        recurrence: RecurrenceModel? = nil,
        ufOrigin: UFModel,
        ufDestination: UFModel,
        origin: String,
        destination: String,
        isReturnCompleted: Bool? = nil,
        isRoundTrip: Bool? = nil,
        isChecklistManuallyCompleted: Bool? = nil
    ) {
        self.id = id
        self.name = name
        self.date = date
        self.UFPicture = UFPicture
        self.type = type
        self.luggage = luggage
        self.reminders = reminders
        self.duration = duration
        self.recurrence = recurrence
        self.ufOrigin = ufOrigin
        self.ufDestination = ufDestination
        self.origin = origin
        self.destination = destination
        self.isReturnCompleted = isReturnCompleted
        self.isRoundTrip = isRoundTrip
        self.isChecklistManuallyCompleted = isChecklistManuallyCompleted
    }
}
