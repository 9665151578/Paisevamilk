import SwiftUI
import SwiftData

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \MilkSupplier.name) private var suppliers: [MilkSupplier]
    @Query(sort: \MilkEntry.date, order: .reverse) private var entries: [MilkEntry]

    @State private var selectedSupplierID: UUID?
    @State private var monthDate = MilkBilling.monthStart(for: Date())
    @State private var editingEntry: MilkEntry?
    @State private var showingAddEntry = false

    private var selectedSupplier: MilkSupplier? {
        if let selectedSupplierID,
           let match = suppliers.first(where: { $0.id == selectedSupplierID }) {
            return match
        }
        return suppliers.first(where: { $0.isDefault && $0.isActive })
            ?? suppliers.first(where: { $0.isActive })
            ?? suppliers.first
    }

    var body: some View {
        NavigationStack {
            Group {
                if let supplier = selectedSupplier {
                    historyContent(supplier: supplier)
                } else {
                    ContentUnavailableView {
                        Label("Supplier add kara", systemImage: "calendar")
                    } description: {
                        Text("Supplier add kelyavar mahinyachi milk history ithe disel.")
                    }
                }
            }
            .navigationTitle("History")
            .sheet(item: $editingEntry) { entry in
                if let supplier = suppliers.first(where: { $0.id == entry.supplierID }) {
                    EntryEditorView(supplier: supplier, entry: entry)
                }
            }
            .sheet(isPresented: $showingAddEntry) {
                if let supplier = selectedSupplier {
                    EntryEditorView(
                        supplier: supplier,
                        entry: nil,
                        initialDate: addEntryDate
                    )
                }
            }
        }
    }

    private var addEntryDate: Date {
        let currentMonth = MilkBilling.monthStart(for: Date())
        return monthDate == currentMonth ? Date() : monthDate
    }

    @ViewBuilder
    private func historyContent(supplier: MilkSupplier) -> some View {
        let supplierEntries = entries.filter { $0.supplierID == supplier.id }
        let monthEntries = MilkBilling.entries(supplierEntries, inMonthOf: monthDate)
        let totals = MilkBilling.totals(for: monthEntries)

        List {
            Section {
                Picker("Supplier", selection: $selectedSupplierID) {
                    ForEach(suppliers) { item in
                        Text(item.name).tag(Optional(item.id))
                    }
                }
                HStack {
                    Button {
                        changeMonth(by: -1)
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                    Spacer()
                    Text(MilkFormat.month(monthDate))
                        .font(.headline)
                    Spacer()
                    Button {
                        changeMonth(by: 1)
                    } label: {
                        Image(systemName: "chevron.right")
                    }
                }
                HStack {
                    Text("Ekun: \(MilkFormat.litres(totals.litres))")
                    Spacer()
                    Text(MilkFormat.inr(totals.amount))
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.paisevaGreen)
                }
            }

            Section("Entries") {
                if monthEntries.isEmpty {
                    Text("Ya mahinyat entry nahi.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(monthEntries) { entry in
                        Button {
                            editingEntry = entry
                        } label: {
                            EntryRow(entry: entry)
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete { offsets in
                        deleteEntries(monthEntries, at: offsets)
                    }
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingAddEntry = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .onAppear {
            if selectedSupplierID == nil {
                selectedSupplierID = supplier.id
            }
        }
    }

    private func changeMonth(by value: Int) {
        if let newDate = Calendar.current.date(byAdding: .month, value: value, to: monthDate) {
            monthDate = MilkBilling.monthStart(for: newDate)
        }
    }

    private func deleteEntries(_ monthEntries: [MilkEntry], at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(monthEntries[index])
        }
        try? modelContext.save()
    }
}
