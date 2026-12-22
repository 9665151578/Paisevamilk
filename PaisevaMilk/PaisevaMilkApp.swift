import SwiftUI
import SwiftData

@main
struct PaisevaMilkApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [MilkSupplier.self, MilkEntry.self, MilkPayment.self])
    }
}
