import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct MilkBackupFile: Codable {
    var version: Int = 1
    var exportedAt: Date = Date()
    var suppliers: [SupplierDTO] = []
    var entries: [EntryDTO] = []
    var payments: [PaymentDTO] = []

    struct SupplierDTO: Codable {
        var id: UUID
        var name: String
        var phone: String
        var notes: String
        var morningDelivery: Bool
        var eveningDelivery: Bool
        var morningQuantity: Double
        var eveningQuantity: Double
        var morningRate: Double
        var eveningRate: Double
        var paymentFrequency: String
        var paymentMethod: String
        var isDefault: Bool
        var isActive: Bool
        var vacationEnabled: Bool
        var vacationStart: Date?
        var vacationEnd: Date?
        var reminderEnabled: Bool
        var reminderHour: Int
        var reminderMinute: Int
    }

    struct EntryDTO: Codable {
        var id: UUID
        var supplierID: UUID
        var date: Date
        var morningQuantity: Double
        var eveningQuantity: Double
        var extraQuantity: Double
        var morningRate: Double
        var eveningRate: Double
        var extraRate: Double
        var morningStatus: String
        var eveningStatus: String
        var note: String
    }

    struct PaymentDTO: Codable {
        var id: UUID
        var supplierID: UUID
        var date: Date
        var amount: Double
        var mode: String
        var note: String
    }
}

enum MilkBackup {

    static func makeBackup(
        suppliers: [MilkSupplier],
        entries: [MilkEntry],
        payments: [MilkPayment]
    ) -> MilkBackupFile {
        var backup = MilkBackupFile()
        backup.suppliers = suppliers.map { supplier in
            MilkBackupFile.SupplierDTO(
                id: supplier.id,
                name: supplier.name,
                phone: supplier.phone,
                notes: supplier.notes,
                morningDelivery: supplier.morningDelivery,
                eveningDelivery: supplier.eveningDelivery,
                morningQuantity: supplier.morningQuantity,
                eveningQuantity: supplier.eveningQuantity,
                morningRate: supplier.morningRate,
                eveningRate: supplier.eveningRate,
                paymentFrequency: supplier.paymentFrequency,
                paymentMethod: supplier.paymentMethod,
                isDefault: supplier.isDefault,
                isActive: supplier.isActive,
                vacationEnabled: supplier.vacationEnabled,
                vacationStart: supplier.vacationStart,
                vacationEnd: supplier.vacationEnd,
                reminderEnabled: supplier.reminderEnabled,
                reminderHour: supplier.reminderHour,
                reminderMinute: supplier.reminderMinute
            )
        }
        backup.entries = entries.map { entry in
            MilkBackupFile.EntryDTO(
                id: entry.id,
                supplierID: entry.supplierID,
                date: entry.date,
                morningQuantity: entry.morningQuantity,
                eveningQuantity: entry.eveningQuantity,
                extraQuantity: entry.extraQuantity,
                morningRate: entry.morningRate,
                eveningRate: entry.eveningRate,
                extraRate: entry.extraRate,
                morningStatus: entry.morningStatusRaw,
                eveningStatus: entry.eveningStatusRaw,
                note: entry.note
            )
        }
        backup.payments = payments.map { payment in
            MilkBackupFile.PaymentDTO(
                id: payment.id,
                supplierID: payment.supplierID,
                date: payment.date,
                amount: payment.amount,
                mode: payment.mode,
                note: payment.note
            )
        }
        return backup
    }

    static func exportData(
        suppliers: [MilkSupplier],
        entries: [MilkEntry],
        payments: [MilkPayment]
    ) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(
            makeBackup(suppliers: suppliers, entries: entries, payments: payments)
        )
    }

    static func decode(_ data: Data) throws -> MilkBackupFile {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(MilkBackupFile.self, from: data)
    }

    static func apply(_ dto: MilkBackupFile.SupplierDTO, to supplier: MilkSupplier) {
        supplier.name = dto.name
        supplier.phone = dto.phone
        supplier.notes = dto.notes
        supplier.morningDelivery = dto.morningDelivery
        supplier.eveningDelivery = dto.eveningDelivery
        supplier.morningQuantity = dto.morningQuantity
        supplier.eveningQuantity = dto.eveningQuantity
        supplier.morningRate = dto.morningRate
        supplier.eveningRate = dto.eveningRate
        supplier.paymentFrequency = dto.paymentFrequency
        supplier.paymentMethod = dto.paymentMethod
        supplier.isDefault = dto.isDefault
        supplier.isActive = dto.isActive
        supplier.vacationEnabled = dto.vacationEnabled
        supplier.vacationStart = dto.vacationStart
        supplier.vacationEnd = dto.vacationEnd
        supplier.reminderEnabled = dto.reminderEnabled
        supplier.reminderHour = dto.reminderHour
        supplier.reminderMinute = dto.reminderMinute
    }

    static func apply(_ dto: MilkBackupFile.EntryDTO, to entry: MilkEntry) {
        entry.supplierID = dto.supplierID
        entry.date = Calendar.current.startOfDay(for: dto.date)
        entry.morningQuantity = dto.morningQuantity
        entry.eveningQuantity = dto.eveningQuantity
        entry.extraQuantity = dto.extraQuantity
        entry.morningRate = dto.morningRate
        entry.eveningRate = dto.eveningRate
        entry.extraRate = dto.extraRate
        entry.morningStatusRaw = dto.morningStatus
        entry.eveningStatusRaw = dto.eveningStatus
        entry.note = dto.note
        entry.updatedAt = Date()
    }

    static func apply(_ dto: MilkBackupFile.PaymentDTO, to payment: MilkPayment) {
        payment.supplierID = dto.supplierID
        payment.date = Calendar.current.startOfDay(for: dto.date)
        payment.amount = dto.amount
        payment.mode = dto.mode
        payment.note = dto.note
    }

    static func csv(entries: [MilkEntry], suppliers: [MilkSupplier]) -> String {
        let names = Dictionary(uniqueKeysWithValues: suppliers.map { ($0.id, $0.name) })
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"

        var lines: [String] = []
        lines.append(
            "date,supplier,morning_qty_l,morning_rate,morning_status,"
                + "evening_qty_l,evening_rate,evening_status,"
                + "extra_qty_l,extra_rate,bill_inr,note"
        )
        for entry in entries.sorted(by: { $0.date < $1.date }) {
            let fields: [String] = [
                formatter.string(from: entry.date),
                names[entry.supplierID] ?? "",
                MilkFormat.trimmedNumber(entry.morningQuantity),
                MilkFormat.trimmedNumber(entry.morningRate),
                entry.morningStatusRaw,
                MilkFormat.trimmedNumber(entry.eveningQuantity),
                MilkFormat.trimmedNumber(entry.eveningRate),
                entry.eveningStatusRaw,
                MilkFormat.trimmedNumber(entry.extraQuantity),
                MilkFormat.trimmedNumber(entry.extraRate),
                String(format: "%.2f", MilkBilling.bill(for: entry)),
                entry.note
            ]
            lines.append(fields.map(csvEscape).joined(separator: ","))
        }
        return lines.joined(separator: "\n") + "\n"
    }

    private static func csvEscape(_ field: String) -> String {
        if field.contains(",") || field.contains("\"") || field.contains("\n") {
            return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return field
    }
}

/// Simple in-memory document used with SwiftUI `fileExporter`.
struct MilkExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json, .commaSeparatedText, .plainText] }

    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
