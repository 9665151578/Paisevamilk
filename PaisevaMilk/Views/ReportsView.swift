import SwiftUI
import SwiftData

struct ReportsView: View {
    @Query(sort: \MilkSupplier.name) private var suppliers: [MilkSupplier]
    @Query(sort: \MilkEntry.date, order: .reverse) private var entries: [MilkEntry]
    @Query(sort: \MilkPayment.date, order: .reverse) private var payments: [MilkPayment]

    @State private var selectedSupplierID: UUID?
    @State private var monthDate = MilkBilling.monthStart(for: Date())
    @State private var showingPayments = false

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
                    reportContent(supplier: supplier)
                } else {
                    ContentUnavailableView {
                        Label("Supplier add kara", systemImage: "chart.bar.fill")
                    } description: {
                        Text("Supplier add kelyavar mahinyacha report ithe disel.")
                    }
                }
            }
            .navigationTitle("Reports")
            .sheet(isPresented: $showingPayments) {
                if let supplier = selectedSupplier {
                    PaymentsView(supplier: supplier)
                }
            }
        }
    }

    @ViewBuilder
    private func reportContent(supplier: MilkSupplier) -> some View {
        let supplierEntries = entries.filter { $0.supplierID == supplier.id }
        let supplierPayments = payments.filter { $0.supplierID == supplier.id }
        let monthEntries = MilkBilling.entries(supplierEntries, inMonthOf: monthDate)
        let monthPayments = MilkBilling.payments(supplierPayments, inMonthOf: monthDate)
        let totals = MilkBilling.totals(for: monthEntries)
        let outstanding = MilkBilling.outstanding(
            entries: supplierEntries,
            payments: supplierPayments
        )
        let due = MilkBilling.dueSplit(
            entries: supplierEntries,
            payments: supplierPayments,
            currentMonthStart: MilkBilling.monthStart(for: Date())
        )
        let receivedCount = statusCount(.received, in: monthEntries)
        let notReceivedCount = statusCount(.notReceived, in: monthEntries)
        let pendingCount = statusCount(.pending, in: monthEntries)
        let maxAmount = max(
            totals.morningAmount,
            max(totals.eveningAmount, totals.extraAmount)
        )

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Picker("Supplier", selection: $selectedSupplierID) {
                    ForEach(suppliers) { item in
                        Text(item.name).tag(Optional(item.id))
                    }
                }
                .pickerStyle(.menu)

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

                LazyVGrid(
                    columns: [GridItem(.flexible()), GridItem(.flexible())],
                    spacing: 12
                ) {
                    SummaryCard(
                        title: "Ekun litre",
                        value: MilkFormat.litres(totals.litres),
                        systemImage: "drop.fill",
                        color: .paisevaBlue
                    )
                    SummaryCard(
                        title: "Mahina bill",
                        value: MilkFormat.inr(totals.amount),
                        systemImage: "indianrupeesign.circle.fill",
                        color: .paisevaGreen
                    )
                    SummaryCard(
                        title: "Ya mahinyat payment",
                        value: MilkFormat.inr(MilkBilling.totalPaid(for: monthPayments)),
                        systemImage: "checkmark.circle.fill",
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
                }

                Text("Session wise")
                    .font(.headline)

                ReportBar(
                    title: "Morning",
                    litres: totals.morningLitres,
                    amount: totals.morningAmount,
                    fraction: fraction(totals.morningAmount, of: maxAmount),
                    color: .paisevaBlue
                )
                ReportBar(
                    title: "Evening",
                    litres: totals.eveningLitres,
                    amount: totals.eveningAmount,
                    fraction: fraction(totals.eveningAmount, of: maxAmount),
                    color: .paisevaGreen
                )
                ReportBar(
                    title: "Extra",
                    litres: totals.extraLitres,
                    amount: totals.extraAmount,
                    fraction: fraction(totals.extraAmount, of: maxAmount),
                    color: .orange
                )

                Text("Delivery status (sessions)")
                    .font(.headline)
                HStack(spacing: 12) {
                    statusBox(title: "Received", count: receivedCount, color: .paisevaGreen)
                    statusBox(title: "Not received", count: notReceivedCount, color: .red)
                    statusBox(title: "Pending", count: pendingCount, color: .orange)
                }

                Button {
                    showingPayments = true
                } label: {
                    Label("Payments bagha / add kara", systemImage: "indianrupeesign.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.paisevaGreen)
            }
            .padding()
        }
        .onAppear {
            if selectedSupplierID == nil {
                selectedSupplierID = supplier.id
            }
        }
    }

    private func statusCount(_ status: DeliveryStatus, in entries: [MilkEntry]) -> Int {
        var count = 0
        for entry in entries {
            if entry.morningStatus == status {
                count += 1
            }
            if entry.eveningStatus == status {
                count += 1
            }
        }
        return count
    }

    private func fraction(_ value: Double, of maximum: Double) -> Double {
        guard maximum > 0 else { return 0 }
        return min(1, max(0, value / maximum))
    }

    private func statusBox(title: String, count: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(count)")
                .font(.headline)
                .foregroundStyle(color)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(10)
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func changeMonth(by value: Int) {
        if let newDate = Calendar.current.date(byAdding: .month, value: value, to: monthDate) {
            monthDate = MilkBilling.monthStart(for: newDate)
        }
    }
}

struct ReportBar: View {
    let title: String
    let litres: Double
    let amount: Double
    let fraction: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Spacer()
                Text("\(MilkFormat.litres(litres)) · \(MilkFormat.inr(amount))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.secondary.opacity(0.15))
                    RoundedRectangle(cornerRadius: 6)
                        .fill(color)
                        .frame(width: geometry.size.width * CGFloat(fraction))
                }
            }
            .frame(height: 12)
        }
    }
}
