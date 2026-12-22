import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            TrackerView()
                .tabItem {
                    Label("Tracker", systemImage: "drop.fill")
                }
            HistoryView()
                .tabItem {
                    Label("History", systemImage: "calendar")
                }
            SuppliersView()
                .tabItem {
                    Label("Suppliers", systemImage: "person.2.fill")
                }
            ReportsView()
                .tabItem {
                    Label("Reports", systemImage: "chart.bar.fill")
                }
        }
        .tint(.paisevaBlue)
    }
}
