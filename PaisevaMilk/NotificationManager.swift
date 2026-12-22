import Foundation
import UserNotifications

enum MilkNotifications {

    static func identifier(for supplierID: UUID) -> String {
        "paiseva-milk-reminder-\(supplierID.uuidString)"
    }

    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    /// Schedules (or cancels) the daily reminder for one supplier.
    /// Safe to call after every supplier save.
    static func reschedule(for supplier: MilkSupplier) {
        let center = UNUserNotificationCenter.current()
        let id = identifier(for: supplier.id)
        center.removePendingNotificationRequests(withIdentifiers: [id])

        guard supplier.reminderEnabled, supplier.isActive else {
            return
        }

        let name = supplier.name
        let hour = supplier.reminderHour
        let minute = supplier.reminderMinute

        Task {
            let granted = await requestPermission()
            guard granted else { return }

            let content = UNMutableNotificationContent()
            content.title = "Paiseva Milk"
            content.body = "\(name) — aajchi milk entry check kara."
            content.sound = .default

            var components = DateComponents()
            components.hour = hour
            components.minute = minute
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: components,
                repeats: true
            )
            let request = UNNotificationRequest(
                identifier: id,
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }
    }

    static func cancel(for supplierID: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [identifier(for: supplierID)]
        )
    }
}
