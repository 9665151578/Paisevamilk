import SwiftUI
import SwiftData

struct EntryEditorView: View {
    let supplier: MilkSupplier
    let entry: MilkEntry?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var allEntries: [MilkEntry]

    @State private var date: Date
    @State private var morningQuantityText: String
    @State private var eveningQuantityText: String
    @State private var extraQuantityText: String
    @State private var morningRateText: String
    @State private var eveningRateText: String
    @State private var extraRateText: String
    @State private var morningStatus: DeliveryStatus
    @State private var eveningStatus: DeliveryStatus
    @State private var note: String
    @State private var errorMessage: String?
    @State private var showingDeleteConfirmation = false

    init(supplier: MilkSupplier, entry: MilkEntry?, initialDate: Date = Date()) {
        self.supplier = supplier
        self.entry = entry
        if let entry {
            _date = State(initialValue: entry.date)
            _morningQuantityText = State(initialValue: MilkFormat.editableNumber(entry.morningQuantity))
            _eveningQuantityText = State(initialValue: MilkFormat.editableNumber(entry.eveningQuantity))
            _extraQuantityText = State(initialValue: MilkFormat.editableNumber(entry.extraQuantity))
            _morningRateText = State(initialValue: MilkFormat.editableNumber(entry.morningRate))
            _eveningRateText = State(initialValue: MilkFormat.editableNumber(entry.eveningRate))
            _extraRateText = State(initialValue: MilkFormat.editableNumber(entry.extraRate))
            _morningStatus = State(initialValue: entry.morningStatus)
            _eveningStatus = State(initialValue: entry.eveningStatus)
            _note = State(initialValue: entry.note)
        } else {
            _date = State(initialValue: initialDate)
            _morningQuantityText = State(
                initialValue: supplier.morningDelivery
                    ? MilkFormat.editableNumber(supplier.morningQuantity) : ""
            )
            _eveningQuantityText = State(
                initialValue: supplier.eveningDelivery
                    ? MilkFormat.editableNumber(supplier.eveningQuantity) : ""
            )
            _extraQuantityText = State(initialValue: "")
            _morningRateText = State(initialValue: MilkFormat.editableNumber(supplier.morningRate))
            _eveningRateText = State(initialValue: MilkFormat.editableNumber(supplier.eveningRate))
            _extraRateText = State(initialValue: MilkFormat.editableNumber(supplier.morningRate))
            _morningStatus = State(initialValue: .pending)
            _eveningStatus = State(initialValue: .pending)
            _note = State(initialValue: "")
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                    if supplier.isVacation(on: date) {
                        Label(
                            "Vacation / paused ya divshi",
                            systemImage: "pause.circle.fill"
                        )
                        .foregroundStyle(.orange)
                    }
                } header: {
                    Text(supplier.name)
                }

                Section("Morning") {
                    numberField("Quantity (litre)", text: $morningQuantityText)
                    numberField("Rate (₹/litre)", text: $morningRateText)
                    statusPicker(selection: $morningStatus)
                }

                Section("Evening") {
                    numberField("Quantity (litre)", text: $eveningQuantityText)
                    numberField("Rate (₹/litre)", text: $eveningRateText)
                    statusPicker(selection: $eveningStatus)
                }

                Section("Extra milk") {
                    numberField("Quantity (litre)", text: $extraQuantityText)
                    numberField("Rate (₹/litre)", text: $extraRateText)
                    Text("Extra fakt morning kinva evening Received asel tar bill madhe count hoto.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Note") {
                    TextField("Note", text: $note, axis: .vertical)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }

                if entry != nil {
                    Section {
                        Button("Delete entry", role: .destructive) {
                            showingDeleteConfirmation = true
                        }
                    }
                }
            }
            .navigationTitle(entry == nil ? "Add Milk Entry" : "Edit Milk Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
            .confirmationDialog(
                "Hi entry delete karaychi ka?",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) { deleteEntry() }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private func numberField(_ title: String, text: Binding<String>) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0", text: text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 110)
        }
    }

    private func statusPicker(selection: Binding<DeliveryStatus>) -> some View {
        Picker("Status", selection: selection) {
            ForEach(DeliveryStatus.allCases) { status in
                Text(status.rawValue).tag(status)
            }
        }
        .pickerStyle(.segmented)
    }

    private func save() {
        guard
            let morningQuantity = MilkFormat.parseNumber(morningQuantityText),
            let eveningQuantity = MilkFormat.parseNumber(eveningQuantityText),
            let extraQuantity = MilkFormat.parseNumber(extraQuantityText),
            let morningRate = MilkFormat.parseNumber(morningRateText),
            let eveningRate = MilkFormat.parseNumber(eveningRateText),
            let extraRate = MilkFormat.parseNumber(extraRateText)
        else {
            errorMessage = "Quantity ani rate madhe fakt barobar number taka."
            return
        }

        let day = Calendar.current.startOfDay(for: date)
        // Upsert: one entry per supplier per date, duplicates nako.
        let existing = entry ?? allEntries.first {
            $0.supplierID == supplier.id
                && Calendar.current.isDate($0.date, inSameDayAs: day)
        }
        let target = existing ?? MilkEntry(supplierID: supplier.id, date: day)
        if existing == nil {
            modelContext.insert(target)
        }

        target.supplierID = supplier.id
        target.date = day
        target.morningQuantity = morningQuantity
        target.eveningQuantity = eveningQuantity
        target.extraQuantity = extraQuantity
        target.morningRate = morningRate
        target.eveningRate = eveningRate
        target.extraRate = extraRate
        target.morningStatus = morningStatus
        target.eveningStatus = eveningStatus
        target.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        target.updatedAt = Date()

        do {
            try modelContext.save()
            dismiss()
        } catch {
            errorMessage = "Save zale nahi: \(error.localizedDescription)"
        }
    }

    private func deleteEntry() {
        guard let entry else { return }
        modelContext.delete(entry)
        try? modelContext.save()
        dismiss()
    }
}
