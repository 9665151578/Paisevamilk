import XCTest
@testable import PaisevaMilk

/// NOTE: This file is NOT wired into PaisevaMilk.xcodeproj yet.
/// To run it, in Xcode add a Unit Testing Bundle target named
/// PaisevaMilkTests and add this file to that target.
final class BillingTests: XCTestCase {

    private func makeEntry(
        supplierID: UUID,
        date: Date,
        morningQuantity: Double,
        morningRate: Double,
        morningStatus: DeliveryStatus,
        eveningQuantity: Double,
        eveningRate: Double,
        eveningStatus: DeliveryStatus,
        extraQuantity: Double = 0,
        extraRate: Double = 0
    ) -> MilkEntry {
        let entry = MilkEntry(supplierID: supplierID, date: date)
        entry.morningQuantity = morningQuantity
        entry.morningRate = morningRate
        entry.morningStatus = morningStatus
        entry.eveningQuantity = eveningQuantity
        entry.eveningRate = eveningRate
        entry.eveningStatus = eveningStatus
        entry.extraQuantity = extraQuantity
        entry.extraRate = extraRate
        return entry
    }

    func testOnlyReceivedSessionsCountAndExtraCountsInFull() {
        let supplierID = UUID()
        // Morning received: 1.5 x 60 = 90
        // Evening not received: 0
        // Extra: one session received, so full 0.5 x 60 = 30
        let entry = makeEntry(
            supplierID: supplierID,
            date: Date(),
            morningQuantity: 1.5,
            morningRate: 60,
            morningStatus: .received,
            eveningQuantity: 1,
            eveningRate: 60,
            eveningStatus: .notReceived,
            extraQuantity: 0.5,
            extraRate: 60
        )
        XCTAssertEqual(MilkBilling.bill(for: entry), 120, accuracy: 0.001)
        XCTAssertEqual(MilkBilling.litres(for: entry), 2.0, accuracy: 0.001)
    }

    func testPendingAndExtraDoNotCountWhenNothingReceived() {
        let supplierID = UUID()
        let entry = makeEntry(
            supplierID: supplierID,
            date: Date(),
            morningQuantity: 2,
            morningRate: 50,
            morningStatus: .pending,
            eveningQuantity: 1,
            eveningRate: 50,
            eveningStatus: .notReceived,
            extraQuantity: 1,
            extraRate: 50
        )
        XCTAssertEqual(MilkBilling.bill(for: entry), 0, accuracy: 0.001)
    }

    func testPreviousAndCurrentDueSplit() {
        let supplierID = UUID()
        let calendar = Calendar.current
        let currentMonthStart = MilkBilling.monthStart(for: Date())
        let previousDate = calendar.date(
            byAdding: .day,
            value: -5,
            to: currentMonthStart
        ) ?? currentMonthStart

        // Previous bill 1000, current bill 600, paid 1200:
        // previous due 0, current due 400, outstanding 400.
        let previous = makeEntry(
            supplierID: supplierID,
            date: previousDate,
            morningQuantity: 10,
            morningRate: 100,
            morningStatus: .received,
            eveningQuantity: 0,
            eveningRate: 0,
            eveningStatus: .pending
        )
        let current = makeEntry(
            supplierID: supplierID,
            date: currentMonthStart,
            morningQuantity: 6,
            morningRate: 100,
            morningStatus: .received,
            eveningQuantity: 0,
            eveningRate: 0,
            eveningStatus: .pending
        )
        let payment = MilkPayment(
            supplierID: supplierID,
            date: currentMonthStart,
            amount: 1200,
            mode: "Cash"
        )

        let due = MilkBilling.dueSplit(
            entries: [previous, current],
            payments: [payment],
            currentMonthStart: currentMonthStart
        )
        XCTAssertEqual(due.previousDue, 0, accuracy: 0.001)
        XCTAssertEqual(due.currentDue, 400, accuracy: 0.001)
        XCTAssertEqual(
            MilkBilling.outstanding(entries: [previous, current], payments: [payment]),
            400,
            accuracy: 0.001
        )
    }
}
