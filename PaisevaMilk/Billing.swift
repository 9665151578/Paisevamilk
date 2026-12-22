import Foundation

/// Billing rules copied from the Paiseva Android milk module:
/// - Only a session marked Received counts in the bill.
/// - Extra milk counts in full when either session is Received.
/// - Outstanding is floored at zero.
/// - Payments are applied to the previous due first.
enum MilkBilling {

    struct Totals {
        var litres: Double = 0
        var amount: Double = 0
        var morningLitres: Double = 0
        var morningAmount: Double = 0
        var eveningLitres: Double = 0
        var eveningAmount: Double = 0
        var extraLitres: Double = 0
        var extraAmount: Double = 0
    }

    struct DueSplit {
        var previousDue: Double = 0
        var currentDue: Double = 0
    }

    static func roundedToPaise(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }

    static func extraCounts(_ entry: MilkEntry) -> Bool {
        entry.extraQuantity > 0
            && (entry.morningStatus == .received || entry.eveningStatus == .received)
    }

    static func bill(for entry: MilkEntry) -> Double {
        var total = 0.0
        if entry.morningStatus == .received {
            total += entry.morningQuantity * entry.morningRate
        }
        if entry.eveningStatus == .received {
            total += entry.eveningQuantity * entry.eveningRate
        }
        if extraCounts(entry) {
            total += entry.extraQuantity * entry.extraRate
        }
        return roundedToPaise(total)
    }

    static func litres(for entry: MilkEntry) -> Double {
        var total = 0.0
        if entry.morningStatus == .received {
            total += entry.morningQuantity
        }
        if entry.eveningStatus == .received {
            total += entry.eveningQuantity
        }
        if extraCounts(entry) {
            total += entry.extraQuantity
        }
        return total
    }

    static func totals(for entries: [MilkEntry]) -> Totals {
        var result = Totals()
        for entry in entries {
            if entry.morningStatus == .received {
                result.morningLitres += entry.morningQuantity
                result.morningAmount += entry.morningQuantity * entry.morningRate
            }
            if entry.eveningStatus == .received {
                result.eveningLitres += entry.eveningQuantity
                result.eveningAmount += entry.eveningQuantity * entry.eveningRate
            }
            if extraCounts(entry) {
                result.extraLitres += entry.extraQuantity
                result.extraAmount += entry.extraQuantity * entry.extraRate
            }
        }
        result.litres = result.morningLitres + result.eveningLitres + result.extraLitres
        result.amount = roundedToPaise(
            result.morningAmount + result.eveningAmount + result.extraAmount
        )
        result.morningAmount = roundedToPaise(result.morningAmount)
        result.eveningAmount = roundedToPaise(result.eveningAmount)
        result.extraAmount = roundedToPaise(result.extraAmount)
        return result
    }

    static func totalBill(for entries: [MilkEntry]) -> Double {
        roundedToPaise(entries.reduce(0) { $0 + bill(for: $1) })
    }

    static func totalPaid(for payments: [MilkPayment]) -> Double {
        roundedToPaise(payments.reduce(0) { $0 + $1.amount })
    }

    static func outstanding(entries: [MilkEntry], payments: [MilkPayment]) -> Double {
        max(0, roundedToPaise(totalBill(for: entries) - totalPaid(for: payments)))
    }

    /// Same split as Android `milkDueSplit`: payments clear the previous
    /// (before this month) due first, then the current month due.
    static func dueSplit(
        entries: [MilkEntry],
        payments: [MilkPayment],
        currentMonthStart: Date
    ) -> DueSplit {
        var before = 0.0
        var current = 0.0
        for entry in entries {
            let amount = bill(for: entry)
            if entry.date < currentMonthStart {
                before += amount
            } else {
                current += amount
            }
        }
        before = roundedToPaise(before)
        current = roundedToPaise(current)
        let paid = totalPaid(for: payments)
        let previousDue = max(0, roundedToPaise(before - paid))
        let paidTowardsCurrent = max(0, paid - before)
        let currentDue = min(current, max(0, roundedToPaise(current - paidTowardsCurrent)))
        return DueSplit(previousDue: previousDue, currentDue: currentDue)
    }

    static func monthStart(for date: Date) -> Date {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: components) ?? calendar.startOfDay(for: date)
    }

    static func nextMonthStart(for date: Date) -> Date {
        let calendar = Calendar.current
        let start = monthStart(for: date)
        return calendar.date(byAdding: .month, value: 1, to: start) ?? start
    }

    static func entries(_ entries: [MilkEntry], inMonthOf date: Date) -> [MilkEntry] {
        let start = monthStart(for: date)
        let end = nextMonthStart(for: date)
        return entries.filter { $0.date >= start && $0.date < end }
    }

    static func payments(_ payments: [MilkPayment], inMonthOf date: Date) -> [MilkPayment] {
        let start = monthStart(for: date)
        let end = nextMonthStart(for: date)
        return payments.filter { $0.date >= start && $0.date < end }
    }
}
