import SwiftUI
import SwiftData

struct SupplierEditorView: View {
    let supplier: MilkSupplier?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var allSuppliers: [MilkSupplier]
    @Query private var allEntries: [MilkEntry]
    @Query private var allPayments: [MilkPayment]

    @State private var name: String
    @State private var phone: String
    @State private var notes: String
    @State private var morningDelivery: Bool
    @State private var eveningDelivery: Bool
    @State private var morningQuantityText: String
    @State private var eveningQuantityText: String
    @State private var morningRateText: String
    @State private var eveningRateText: String
    @State private var paymentFrequency: String
    @State private var paymentMethod: String
    @State private var isDefault: Bool
    @State private var isActive: Bool
    @State private var vacationEnabled: Bool
    @State private var vacationStart: Date
    @State private var vacationEnd: Date
    @State private var reminderEnabled: Bool
    @State private var reminderTime: Date
    @State private var errorMessage: String?
    @State private var showingDeleteConfirmation = false

    private let frequencies = ["Monthly", "Weekly", "Daily"]
    private let methods = ["Cash", "UPI", "Bank Transfer", "Other"]

    init(supplier: MilkSupplier?) {
        self.supplier = supplier
        let calendar = Calendar.current
        if let supplier {
            _name = State(initialValue: supplier.name)
            _phone = State(initialValue: supplier.phone)
            _notes = State(initialValue: supplier.notes)
            _morningDelivery = State(initialValue: supplier.morningDelivery)
            _eveningDelivery = State(initialValue: supplier.eveningDelivery)
            _morningQuantityText = State(initialValue: MilkFormat.editableNumber(supplier.morningQuantity))
            _eveningQuantityText = State(initialValue: MilkFormat.editableNumber(supplier.eveningQuantity))
            _morningRateText = State(initialValue: MilkFormat.editableNumber(supplier.morningRate))
            _eveningRateText = State(initialValue: MilkFormat.editableNumber(supplier.eveningRate))
            _paymentFrequency = State(initialValue: supplier.paymentFrequency)
            _paymentMethod = State(initialValue: supplier.paymentMethod)
            _isDefault = State(initialValue: supplier.isDefault)
            _isActive = State(initialValue: supplier.isActive)
            _vacationEnabled = State(initialValue: supplier.vacationEnabled)
            _vacationStart = State(initialValue: supplier.vacationStart ?? Date())
            _vacationEnd = State(
                initialValue: supplier.vacationEnd
                    ?? calendar.date(byAdding: .day, value: 7, to: Date()) ?? Date()
            )
            _reminderEnabled = State(initialValue: supplier.reminderEnabled)
            var components = DateComponents()
            components.hour = supplier.reminderHour
            components.minute = supplier.reminderMinute
            _reminderTime = State(initialValue: calendar.date(from: components) ?? Date())
        } else {
            _name = State(initialValue: "")
            _phone = State(initialValue: "")
            _notes = State(initialValue: "")
            _morningDelivery = State(initialValue: true)
            _eveningDelivery = State(initialValue: true)
            _morningQuantityText = State(initialValue: "")
            _eveningQuantityText = State(initialValue: "")
            _morningRateText = State(initialValue: "")
            _eveningRateText = State(initialValue: "")
            _paymentFrequency = State(initialValue: "Monthly")
            _paymentMethod = State(initialValue: "Cash")
            _isDefault = State(initialValue: false)
            _isActive = State(initialValue: true)
            _vacationEnabled = State(initialValue: false)
            _vacationStart = State(initialValue: Date())
            _vacationEnd = State(
                initialValue: calendar.date(byAdding: .day, value: 7, to: Date()) ?? Date()
            )
            _reminderEnabled = State(initialValue: false)
            var components = DateComponents()
            components.hour = 9
            components.minute = 0
            _reminderTime = State(initialValue: calendar.date(from: components) ?? Date())
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Supplier") {
                    TextField("Nav", text: $name)
                    TextField("Phone", text: $phone)
                        .keyboardType(.phonePad)
                    TextField("Notes", text: $notes, axis: .vertical)
                    Toggle("Default supplier", isOn: $isDefault)
                    Toggle("Active", isOn: $isActive)
                }

                Section("Morning") {
                    Toggle("Morning delivery", isOn: $morningDelivery)
                    numberField("Default quantity (litre)", text: $morningQuantityText)
                    numberField("Rate (₹/litre)", text: $morningRateText)
                }

                Section("Evening") {
                    Toggle("Evening delivery", isOn: $eveningDelivery)
                    numberField("Default quantity (litre)", text: $eveningQuantityText)
                    numberField("Rate (₹/litre)", text: $eveningRateText)
                }

                Section("Payment") {
                    Picker("Frequency", selection: $paymentFrequency) {
                        ForEach(frequencies, id: \.self) { value in
                            Text(value).tag(value)
                        }
                    }
                    Picker("Method", selection: $paymentMethod) {
                        ForEach(methods, id: \.self) { value in
                            Text(value).tag(value)
                        }
                    }
                }

                Section("Vacation / pause") {
                    Toggle("Vacation mode", isOn: $vacationEnabled)
                    if vacationEnabled {
                        DatePicker("Start", selection: $vacationStart, displayedComponents: .date)
                        DatePicker("End", selection: $vacationEnd, displayedComponents: .date)
                    }
                }

                Section("Reminder") {
                    Toggle("Daily reminder", isOn: $reminderEnabled)
                    if reminderEnabled {
                        DatePicker(
                            "Vel",
                            selection: $reminderTime,
                            displayedComponents: .hourAndMinute
                        )
                        Text("Reminder sathi notification permission lagel; Save kelyavar iPhone vicharel.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }

                if supplier != nil {
                    Section {
                        Button("Delete supplier", role: .destructive) {
                            showingDeleteConfirmation = true
                        }
                    }
                }
            }
            .navigationTitle(supplier == nil ? "Add Supplier" : "Edit Supplier")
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
                "Supplier sobat tyachya entries ani payments pan delete hotil. Nakki ka?",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) { deleteSupplier() }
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

    private func save() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else {
            errorMessage = "Supplier che nav taka."
            return
        }
        guard
            let morningQuantity = MilkFormat.parseNumber(morningQuantityText),
            let eveningQuantity = MilkFormat.parseNumber(eveningQuantityText),
            let morningRate = MilkFormat.parseNumber(morningRateText),
            let eveningRate = MilkFormat.parseNumber(eveningRateText)
        else {
            errorMessage = "Quantity ani rate madhe fakt barobar number taka."
            return
        }
        if vacationEnabled
            && Calendar.current.startOfDay(for: vacationEnd)
                < Calendar.current.startOfDay(for: vacationStart) {
            errorMessage = "Vacation end date start date nantar pahije."
            return
        }

        let target = supplier ?? MilkSupplier(name: cleanName)
        if supplier == nil {
            modelContext.insert(target)
        }

        target.name = cleanName
        target.phone = phone.trimmingCharacters(in: .whitespaces)
        target.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        target.morningDelivery = morningDelivery
        target.eveningDelivery = eveningDelivery
        target.morningQuantity = morningQuantity
        target.eveningQuantity = eveningQuantity
        target.morningRate = morningRate
        target.eveningRate = eveningRate
        target.paymentFrequency = paymentFrequency
        target.paymentMethod = paymentMethod
        target.isDefault = isDefault
        target.isActive = isActive
        target.vacationEnabled = vacationEnabled
        target.vacationStart = vacationEnabled
            ? Calendar.current.startOfDay(for: vacationStart) : nil
        target.vacationEnd = vacationEnabled
            ? Calendar.current.startOfDay(for: vacationEnd) : nil
        target.reminderEnabled = reminderEnabled
        let timeComponents = Calendar.current.dateComponents(
            [.hour, .minute],
            from: reminderTime
        )
        target.reminderHour = timeComponents.hour ?? 9
        target.reminderMinute = timeComponents.minute ?? 0

        if isDefault {
            for other in allSuppliers where other.id != target.id {
                other.isDefault = false
            }
        }

        do {
            try modelContext.save()
            MilkNotifications.reschedule(for: target)
            dismiss()
        } catch {
            errorMessage = "Save zale nahi: \(error.localizedDescription)"
        }
    }

    private func deleteSupplier() {
        guard let supplier else { return }
        MilkNotifications.cancel(for: supplier.id)
        for entry in allEntries where entry.supplierID == supplier.id {
            modelContext.delete(entry)
        }
        for payment in allPayments where payment.supplierID == supplier.id {
            modelContext.delete(payment)
        }
        modelContext.delete(supplier)
        try? modelContext.save()
        dismiss()
    }
}
