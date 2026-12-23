import SwiftUI
import SwiftData

struct PaymentsView: View {
    let supplier: MilkSupplier

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \MilkEntry.date) private var allEntries: [MilkEntry]
    @Query(sort: \MilkPayment.date, order: .reverse) private var allPayments: [MilkPayment]

    @State private var amountText = ""
    @State private var date = Date()
    @State private var mode = "Cash"
    @State private var note = ""
    @State private var errorMessage: String?

    private let modes = ["Cash", "UPI", "Bank Transfer", "Other"]

    private var entries: [MilkEntry] {
        allEntries.filter { $0.supplierID == supplier.id }
    }

    private var payments: [MilkPayment] {
        allPayments.filter { $0.supplierID == supplier.id }
    }

    private var outstanding: Double {
        MilkBilling.outstanding(entries: entries, payments: payments)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Text("Outstanding")
                        Spacer()
                        Text(MilkFormat.inr(outstanding))
                            .fontWeight(.bold)
                            .foregroundStyle(outstanding > 0 ? Color.red : Color.paisevaGreen)
                    }
                    HStack {
                        Text("Ekun payment")
                        Spacer()
                        Text(MilkFormat.inr(MilkBilling.totalPaid(for: payments)))
                    }
                } header: {
                    Text(supplier.name)
                }

                Section("Navin payment") {
                    HStack {
                        Text("Amount (₹)")
                        Spacer()
                        TextField("0", text: $amountText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 130)
                    }
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                    Picker("Mode", selection: $mode) {
                        ForEach(modes, id: \.self) { value in
                            Text(value).tag(value)
                        }
                    }
                    TextField("Note", text: $note)
                    if let errorMessage {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                    Button("Payment add kara") {
                        addPayment()
                    }
                    .disabled(outstanding <= 0)
                }

                Section("Payment history") {
                    if payments.isEmpty {
                        Text("Ajun payment nahi.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(payments) { payment in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(MilkFormat.day(payment.date))
                                    Spacer()
                                    Text(MilkFormat.inr(payment.amount))
                                        .fontWeight(.semibold)
                                        .foregroundStyle(Color.paisevaGreen)
                                }
                                Text(payment.note.isEmpty ? payment.mode : "\(payment.mode) · \(payment.note)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .onDelete(perform: deletePayments)
                    }
                }
            }
            .navigationTitle("Payments")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                mode = modes.contains(supplier.paymentMethod)
                    ? supplier.paymentMethod : "Cash"
                if amountText.isEmpty, outstanding > 0 {
                    amountText = MilkFormat.trimmedNumber(outstanding)
                }
            }
        }
    }

    private func addPayment() {
        guard let amount = MilkFormat.parseNumber(amountText), amount > 0 else {
            errorMessage = "Barobar amount taka."
            return
        }
        let roundedAmount = MilkBilling.roundedToPaise(amount)
        guard roundedAmount <= outstanding + 0.005 else {
            errorMessage = "Payment outstanding peksha jast nako. Outstanding: \(MilkFormat.inr(outstanding))"
            return
        }

        let payment = MilkPayment(
            supplierID: supplier.id,
            date: date,
            amount: roundedAmount,
            mode: mode,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        modelContext.insert(payment)
        do {
            try modelContext.save()
            amountText = ""
            note = ""
            errorMessage = nil
        } catch {
            errorMessage = "Save zale nahi: \(error.localizedDescription)"
        }
    }

    private func deletePayments(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(payments[index])
        }
        try? modelContext.save()
    }
}
