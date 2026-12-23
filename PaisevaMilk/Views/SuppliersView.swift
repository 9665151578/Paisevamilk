import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct SuppliersView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \MilkSupplier.name) private var suppliers: [MilkSupplier]
    @Query(sort: \MilkEntry.date) private var entries: [MilkEntry]
    @Query(sort: \MilkPayment.date) private var payments: [MilkPayment]

    @State private var showingAddSupplier = false
    @State private var editingSupplier: MilkSupplier?
    @State private var showingJSONExporter = false
    @State private var showingCSVExporter = false
    @State private var showingImporter = false
    @State private var exportDocument = MilkExportDocument(data: Data())
    @State private var backupMessage: String?

    var body: some View {
        NavigationStack {
            List {
                if suppliers.isEmpty {
                    Section {
                        ContentUnavailableView {
                            Label("Supplier nahi", systemImage: "person.2.fill")
                        } description: {
                            Text("Pahila supplier add kara — nav, morning/evening quantity ani rate.")
                        } actions: {
                            Button("Add Supplier") {
                                showingAddSupplier = true
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.paisevaBlue)
                        }
                    }
                } else {
                    Section("Suppliers") {
                        ForEach(suppliers) { supplier in
                            Button {
                                editingSupplier = supplier
                            } label: {
                                supplierRow(supplier)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Section("Backup") {
                    Button {
                        prepareJSONExport()
                    } label: {
                        Label("JSON backup export", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        showingImporter = true
                    } label: {
                        Label("JSON backup import", systemImage: "square.and.arrow.down")
                    }
                    Button {
                        prepareCSVExport()
                    } label: {
                        Label("Entries CSV export", systemImage: "tablecells")
                    }
                    if let backupMessage {
                        Text(backupMessage)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Text("Import madhe same supplier/entry/payment update hoto, duplicate banat nahi. Android Paiseva cha backup ya version madhe import hot nahi.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Suppliers")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddSupplier = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddSupplier) {
                SupplierEditorView(supplier: nil)
            }
            .sheet(item: $editingSupplier) { supplier in
                SupplierEditorView(supplier: supplier)
            }
            .fileExporter(
                isPresented: $showingJSONExporter,
                document: exportDocument,
                contentType: .json,
                defaultFilename: "PaisevaMilk-backup"
            ) { result in
                switch result {
                case .success:
                    backupMessage = "JSON backup export zala."
                case .failure(let error):
                    backupMessage = "Export zale nahi: \(error.localizedDescription)"
                }
            }
            .fileExporter(
                isPresented: $showingCSVExporter,
                document: exportDocument,
                contentType: .commaSeparatedText,
                defaultFilename: "PaisevaMilk-entries"
            ) { result in
                switch result {
                case .success:
                    backupMessage = "CSV export zala."
                case .failure(let error):
                    backupMessage = "Export zale nahi: \(error.localizedDescription)"
                }
            }
            .fileImporter(
                isPresented: $showingImporter,
                allowedContentTypes: [.json]
            ) { result in
                importBackup(result: result)
            }
        }
    }

    @ViewBuilder
    private func supplierRow(_ supplier: MilkSupplier) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(supplier.name)
                    .font(.headline)
                if supplier.isDefault {
                    Text("Default")
                        .font(.caption2)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.paisevaBlue.opacity(0.15))
                        .foregroundStyle(Color.paisevaBlue)
                        .clipShape(Capsule())
                }
                if !supplier.isActive {
                    Text("Inactive")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if supplier.reminderEnabled {
                    Image(systemName: "bell.fill")
                        .foregroundStyle(.orange)
                }
                if supplier.isVacation(on: Date()) {
                    Image(systemName: "pause.circle.fill")
                        .foregroundStyle(.orange)
                }
            }
            Text(
                "Morning \(MilkFormat.litres(supplier.morningQuantity)) @ \(MilkFormat.rate(supplier.morningRate)) · "
                    + "Evening \(MilkFormat.litres(supplier.eveningQuantity)) @ \(MilkFormat.rate(supplier.eveningRate))"
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            if !supplier.phone.isEmpty {
                Text(supplier.phone)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private func prepareJSONExport() {
        do {
            let data = try MilkBackup.exportData(
                suppliers: suppliers,
                entries: entries,
                payments: payments
            )
            exportDocument = MilkExportDocument(data: data)
            showingJSONExporter = true
        } catch {
            backupMessage = "Export tayar zale nahi: \(error.localizedDescription)"
        }
    }

    private func prepareCSVExport() {
        let csv = MilkBackup.csv(entries: entries, suppliers: suppliers)
        exportDocument = MilkExportDocument(data: Data(csv.utf8))
        showingCSVExporter = true
    }

    private func importBackup(result: Result<URL, Error>) {
        switch result {
        case .failure(let error):
            backupMessage = "Import zale nahi: \(error.localizedDescription)"
        case .success(let url):
            let didAccess = url.startAccessingSecurityScopedResource()
            defer {
                if didAccess {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            do {
                let data = try Data(contentsOf: url)
                let backup = try MilkBackup.decode(data)
                try merge(backup)
                backupMessage = "Import zala: \(backup.suppliers.count) suppliers, "
                    + "\(backup.entries.count) entries, \(backup.payments.count) payments."
            } catch {
                backupMessage = "Import zale nahi: \(error.localizedDescription)"
            }
        }
    }

    private func merge(_ backup: MilkBackupFile) throws {
        for dto in backup.suppliers {
            if let existing = suppliers.first(where: { $0.id == dto.id }) {
                MilkBackup.apply(dto, to: existing)
                MilkNotifications.reschedule(for: existing)
            } else {
                let supplier = MilkSupplier(name: dto.name)
                supplier.id = dto.id
                MilkBackup.apply(dto, to: supplier)
                modelContext.insert(supplier)
                MilkNotifications.reschedule(for: supplier)
            }
        }
        for dto in backup.entries {
            let day = Calendar.current.startOfDay(for: dto.date)
            let existing = entries.first(where: { $0.id == dto.id })
                ?? entries.first(where: {
                    $0.supplierID == dto.supplierID
                        && Calendar.current.isDate($0.date, inSameDayAs: day)
                })
            if let existing {
                MilkBackup.apply(dto, to: existing)
            } else {
                let entry = MilkEntry(supplierID: dto.supplierID, date: day)
                entry.id = dto.id
                MilkBackup.apply(dto, to: entry)
                modelContext.insert(entry)
            }
        }
        for dto in backup.payments {
            if let existing = payments.first(where: { $0.id == dto.id }) {
                MilkBackup.apply(dto, to: existing)
            } else {
                let payment = MilkPayment(
                    supplierID: dto.supplierID,
                    date: dto.date,
                    amount: dto.amount,
                    mode: dto.mode,
                    note: dto.note
                )
                payment.id = dto.id
                modelContext.insert(payment)
            }
        }
        try modelContext.save()
    }
}
