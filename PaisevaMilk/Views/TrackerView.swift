import SwiftUI
import SwiftData

struct TrackerView: View {
    @Query(sort: \MilkSupplier.name) private var suppliers: [MilkSupplier]
    @Query(sort: \MilkEntry.date, order: .reverse) private var entries: [MilkEntry]
    @Query(sort: \MilkPayment.date, order: .reverse) private var payments: [MilkPayment]

    @State private var selectedSupplierID: UUID?
    @State private var showingAddEntry = false
    @State private var showingAddSupplier = false
    @State private var showingPayments = false
    @State private var editingEntry: MilkEntry?

    private var selectedSupplier: MilkSupplier? {
        if let selectedSupplierID,
           let match = suppliers.first(where: { $0.id == selectedSupplierID }) {
            return match
        }
        return suppliers.first(where: { $0.isDefault && $0.isActive })
            ?? suppliers.first(where: { $0.isActive })
            ?? suppliers.first
    }

    private func supplierEntries(_ supplier: MilkSupplier) -> [MilkEntry] {
        entries.filter { $0.supplierID == supplier.id }
    }

    private func supplierPayments(_ supplier: MilkSupplier) -> [MilkPayment] {
        payments.filter { $0.supplierID == supplier.id }
    }

    var body: some View {
        NavigationStack {
            Group {
                if suppliers.isEmpty {
                    emptyState
                } else if let supplier = selectedSupplier {
                    trackerContent(supplier: supplier)
                } else {
                    emptyState
                }
            }
            .navigationTitle("Paiseva Milk")
            .sheet(isPresented: $showingAddSupplier) {
                SupplierEditorView(supplier: nil)
            }
            .sheet(isPresented: $showingAddEntry) {
                if let supplier = selectedSupplier {
                    EntryEditorView(supplier: supplier, entry: nil)
                }
            }
            .sheet(isPresented: $showingPayments) {
                if let supplier = selectedSupplier {
                    PaymentsView(supplier: supplier)
                }
            }
            .sheet(item: $editingEntry) { entry in
                if let supplier = suppliers.first(where: { $0.id == entry.supplierID }) {
                    EntryEditorView(supplier: supplier, entry: entry)
                }
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Supplier add kara", systemImage: "drop.fill")
        } description: {
            Text("Pahila milk supplier add kela ki rojchi entry, bill ani payment ithe disel.")
        } actions: {
            Button("Add Supplier") {
                showingAddSupplier = true
            }
            .buttonStyle(.borderedProminent)
            .tint(.paisevaBlue)
        }
    }

    @ViewBuilder
    private func trackerContent(supplier: MilkSupplier) -> some View {
        let myEntries = supplierEntries(supplier)
        let myPayments = supplierPayments(supplier)
        let monthEntries = MilkBilling.entries(myEntries, inMonthOf: Date())
        let monthTotals = MilkBilling.totals(for: monthEntries)
        let outstanding = MilkBilling.outstanding(entries: myEntries, payments: myPayments)
        let due = MilkBilling.dueSplit(
            entries: myEntries,
            payments: myPayments,
            currentMonthStart: MilkBilling.monthStart(for: Date())
        )
        let sevenDaysAgo = Calendar.current.date(
            byAdding: .day,
            value: -6,
            to: Calendar.current.startOfDay(for: Date())
        ) ?? Date()
        let lastSeven = myEntries.filter { $0.date >= sevenDaysAgo }

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Picker("Supplier", selection: $selectedSupplierID) {
                    ForEach(suppliers) { item in
                        Text(item.isActive ? item.name : "\(item.name) (inactive)")
                            .tag(Optional(item.id))
                    }
                }
                .pickerStyle(.menu)

                if supplier.isVacation(on: Date()) {
                    Label(
                        "Aaj vacation / paused ahe",
                        systemImage: "pause.circle.fill"
                    )
                    .foregroundStyle(.orange)
                    .font(.subheadline)
                }

                Text(MilkFormat.month(Date()))
                    .font(.headline)
                    .foregroundStyle(Color.paisevaBlue)

                LazyVGrid(
                    columns: [GridItem(.flexible()), GridItem(.flexible())],
                    spacing: 12
                ) {
                    SummaryCard(
                        title: "Ya mahinyat",
                        value: MilkFormat.litres(monthTotals.litres),
                        systemImage: "drop.fill",
                        color: .paisevaBlue
                    )
                    SummaryCard(
                        title: "Mahina bill",
                        value: MilkFormat.inr(monthTotals.amount),
                        systemImage: "indianrupeesign.circle.fill",
                        color: .paisevaGreen
                    )
                    SummaryCard(
                        title: "Outstanding",
                        value: MilkFormat.inr(outstanding),
                        systemImage: "exclamationmark.circle.fill",
                        color: outstanding > 0 ? .red : .paisevaGreen
                    )
                    SummaryCard(
                        title: "Previous due",
                        value: MilkFormat.inr(due.previousDue),
                        systemImage: "clock.arrow.circlepath",
                        color: .orange
                    )
                    SummaryCard(
                        title: "Current due",
                        value: MilkFormat.inr(due.currentDue),
                        systemImage: "calendar",
                        color: .paisevaBlue
                    )
                    SummaryCard(
                        title: "Ekun payment",
                        value: MilkFormat.inr(MilkBilling.totalPaid(for: myPayments)),
                        systemImage: "checkmark.circle.fill",
                        color: .paisevaGreen
                    )
                }

                HStack(spacing: 12) {
                    Button {
                        showingAddEntry = true
                    } label: {
                        Label("Aajchi entry", systemImage: "plus.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.paisevaBlue)

                    Button {
                        showingPayments = true
                    } label: {
                        Label("Payment", systemImage: "indianrupeesign.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.paisevaGreen)
                }

                Text("Last 7 days")
                    .font(.headline)

                if lastSeven.isEmpty {
                    Text("Ya 7 divsat entry nahi. \"Aajchi entry\" varun suru kara.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(lastSeven) { entry in
                        Button {
                            editingEntry = entry
                        } label: {
                            EntryRow(entry: entry)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding()
        }
        .onAppear {
            if selectedSupplierID == nil {
                selectedSupplierID = supplier.id
            }
        }
    }
}

struct EntryRow: View {
    let entry: MilkEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(MilkFormat.shortDay(entry.date))
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Spacer()
                Text(MilkFormat.inr(MilkBilling.bill(for: entry)))
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.paisevaGreen)
            }
            Text(
                "Morning \(MilkFormat.litres(entry.morningQuantity)) · "
                    + "Evening \(MilkFormat.litres(entry.eveningQuantity)) · "
                    + "Extra \(MilkFormat.litres(entry.extraQuantity))"
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                StatusBadge(label: "Morning", status: entry.morningStatus)
                StatusBadge(label: "Evening", status: entry.eveningStatus)
            }
            if !entry.note.isEmpty {
                Text(entry.note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
