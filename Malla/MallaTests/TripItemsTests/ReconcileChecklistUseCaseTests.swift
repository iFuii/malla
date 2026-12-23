import Foundation
import Testing
@testable import Malla

@MainActor
struct ReconcileChecklistUseCaseTests {
    private let reconcile = ReconcileChecklistUseCase()
    private let generator = GenerateChecklistUseCase()

    @Test("Catalog keys are unique and survive a change in duration and bags")
    func stableCatalogKeys() {
        let first = generator.execute(for: Fixture.trip(luggageIDs: [UUID()]))
        let second = generator.execute(for: Fixture.trip(duration: 6, luggageIDs: [UUID()]))
        #expect(Set(first.compactMap(\.catalogID)).count == first.count)
        #expect(first.map(\.catalogID) == second.map(\.catalogID))
    }

    @Test("Legacy quantities are classified once using the old suggestion", arguments: [3, 7])
    func inferLegacyQuantity(quantity: Int) throws {
        let bag = UUID()
        let original = Fixture.trip(duration: 3, luggageIDs: [bag])
        var revised = original
        revised.duration = 7
        let saved = Items(
            name: "Camisetas", quantity: quantity, isChecked: true,
            isQuantityEdited: nil, luggageID: bag, tripID: original.id
        )
        let changes = reconcile.execute(previous: original, revised: revised, items: [saved], isLegacyReturn: false)
        let first = try #require(changes.updates.first)
        #expect(first.id == saved.id)
        #expect(first.isChecked)
        #expect(first.catalogID == "shirts")
        #expect(first.isQuantityEdited == (quantity == 7))
        #expect(first.quantity == 7)

        let next = reconcile.execute(previous: revised, revised: original, items: [first], isLegacyReturn: false)
        #expect((next.updates.first ?? first).quantity == quantity)
        #expect(next.deletions.isEmpty)
        #expect(next.inserts.isEmpty)
    }

    @Test("A matching label cannot merge a custom item with the catalog or another trip")
    func itemIdentity() throws {
        let bag = UUID()
        let before = Fixture.trip(luggageIDs: [bag])
        var after = before
        after.duration = 5
        let custom = Items(name: "Camisetas", quantity: 9, isCustom: true, luggageID: bag, tripID: before.id)
        let other = Items(name: "Camisetas", quantity: 3, luggageID: bag, tripID: UUID())
        let catalog = Items(
            name: "Nome antigo", quantity: 3, catalogID: "shirts", luggageID: bag, tripID: before.id
        )
        let changes = reconcile.execute(
            previous: before, revised: after, items: [custom, other, catalog], isLegacyReturn: false
        )
        #expect(changes.updates.map(\.id) == [catalog.id])
        #expect(changes.updates.first?.quantity == 5)
        #expect(changes.inserts.isEmpty)
        #expect(changes.deletions.isEmpty)
    }

    @Test("A purpose change removes only untouched extras", arguments: ["checked", "edited", "untouched"])
    func obsoleteExtras(state: String) {
        let bag = UUID()
        let before = Fixture.trip(luggageIDs: [bag])
        var after = before
        after.type = .work
        let saved = Items(
            name: "Chinelo", quantity: 1, isChecked: state == "checked", isQuantityEdited: state == "edited",
            catalogID: "flipFlops", luggageID: bag, tripID: before.id
        )
        let changes = reconcile.execute(previous: before, revised: after, items: [saved], isLegacyReturn: false)
        #expect(changes.deletions.contains(saved.id) == (state == "untouched"))
        #expect(Set(changes.inserts.compactMap(\.catalogID)) == ["laptop", "laptopCharger"])
    }
}
