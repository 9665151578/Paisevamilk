import Foundation
import SwiftData

enum DeliveryStatus: String, CaseIterable, Identifiable {
    case pending = "Pending"
    case received = "Received"
    case notReceived = "Not received"

    var id: String { rawValue }
}

@Model
final class MilkSupplier {
    var id: UUID = UUID()
    var name: String = ""
    var phone: String = ""
    var notes: String = ""
    var morningDelivery: Bool = true
    var eveningDelivery: Bool = true
    var morningQuantity: Double = 0
    var eveningQuantity: Double = 0
    var morningRate: Double = 0
    var eveningRate: Double = 0
    var paymentFrequency: String = "Monthly"
    var paymentMethod: String = "Cash"
    var isDefault: Bool = false
    var isActive: Bool = true
    var vacationEnabled: Bool = false
    var vacationStart: Date?
    var vacationEnd: Date?
    var reminderEnabled: Bool = false
    var reminderHour: Int = 9
    var reminderMinute: Int = 0
    var createdAt: Date = Date()

    init(name: String = "") {
        self.name = name
    }

    func isVacation(on date: Date) -> Bool {
        guard vacationEnabled, let start = vacationStart, let end = vacationEnd else {
            return false
        }
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: date)
        let firstDay = calendar.startOfDay(for: start)
        let lastDay = calendar.startOfDay(for: end)
        return day >= firstDay && day <= lastDay
    }
}

@Model
final class MilkEntry {
    var id: UUID = UUID()
    var supplierID: UUID = UUID()
    var date: Date = Date()
    var morningQuantity: Double = 0
    var eveningQuantity: Double = 0
    var extraQuantity: Double = 0
    var morningRate: Double = 0
    var eveningRate: Double = 0
    var extraRate: Double = 0
    var morningStatusRaw: String = DeliveryStatus.pending.rawValue
    var eveningStatusRaw: String = DeliveryStatus.pending.rawValue
    var note: String = ""
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    init(supplierID: UUID, date: Date) {
        self.supplierID = supplierID
        self.date = Calendar.current.startOfDay(for: date)
    }

    var morningStatus: DeliveryStatus {
        get { DeliveryStatus(rawValue: morningStatusRaw) ?? .pending }
        set { morningStatusRaw = newValue.rawValue }
    }

    var eveningStatus: DeliveryStatus {
        get { DeliveryStatus(rawValue: eveningStatusRaw) ?? .pending }
        set { eveningStatusRaw = newValue.rawValue }
    }
}

@Model
final class MilkPayment {
    var id: UUID = UUID()
    var supplierID: UUID = UUID()
    var date: Date = Date()
    var amount: Double = 0
    var mode: String = "Cash"
    var note: String = ""
    var createdAt: Date = Date()

    init(supplierID: UUID, date: Date, amount: Double, mode: String, note: String = "") {
        self.supplierID = supplierID
        self.date = Calendar.current.startOfDay(for: date)
        self.amount = amount
        self.mode = mode
        self.note = note
    }
}
