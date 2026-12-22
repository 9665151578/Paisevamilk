import Foundation
import SwiftUI

extension Color {
    static let paisevaBlue = Color(red: 21 / 255, green: 101 / 255, blue: 192 / 255)
    static let paisevaGreen = Color(red: 46 / 255, green: 125 / 255, blue: 50 / 255)
}

enum MilkFormat {
    static func inr(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = Locale(identifier: "en_IN")
        formatter.currencyCode = "INR"
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: amount)) ?? "₹\(amount)"
    }

    static func litres(_ value: Double) -> String {
        "\(trimmedNumber(value)) L"
    }

    static func rate(_ value: Double) -> String {
        "\(inr(value))/L"
    }

    /// "1.50" -> "1.5", "2.00" -> "2"
    static func trimmedNumber(_ value: Double) -> String {
        var text = String(format: "%.2f", value)
        if text.contains(".") {
            while text.hasSuffix("0") {
                text.removeLast()
            }
            if text.hasSuffix(".") {
                text.removeLast()
            }
        }
        return text
    }

    static func editableNumber(_ value: Double) -> String {
        value == 0 ? "" : trimmedNumber(value)
    }

    static func parseNumber(_ text: String) -> Double? {
        let cleaned = text
            .trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: ",", with: ".")
        if cleaned.isEmpty {
            return 0
        }
        guard let value = Double(cleaned), value >= 0 else {
            return nil
        }
        return value
    }

    static func day(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_IN")
        formatter.dateFormat = "EEE, d MMM yyyy"
        return formatter.string(from: date)
    }

    static func shortDay(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_IN")
        formatter.dateFormat = "EEE d MMM"
        return formatter.string(from: date)
    }

    static func month(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_IN")
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date)
    }

    static func time(hour: Int, minute: Int) -> String {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        let date = Calendar.current.date(from: components) ?? Date()
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_IN")
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
}

struct SummaryCard: View {
    let title: String
    let value: String
    let systemImage: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: systemImage)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline)
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct StatusBadge: View {
    let label: String
    let status: DeliveryStatus

    var body: some View {
        Text("\(label): \(status.rawValue)")
            .font(.caption2)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(badgeColor.opacity(0.15))
            .foregroundStyle(badgeColor)
            .clipShape(Capsule())
    }

    private var badgeColor: Color {
        switch status {
        case .received:
            return .paisevaGreen
        case .notReceived:
            return .red
        case .pending:
            return .orange
        }
    }
}
