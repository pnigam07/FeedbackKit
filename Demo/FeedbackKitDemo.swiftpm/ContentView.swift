import SwiftUI
import FeedbackKit

struct ContentView: View {
    var body: some View {
        TabView {
            TodayView()
                .tabItem { Label("Today", systemImage: "sun.max") }
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gear") }
        }
    }
}

/// A pretend home screen: the card sits on top, and saving an entry is a happy moment.
struct TodayView: View {
    @State private var saveFailed = false

    var body: some View {
        NavigationStack {
            List {
                HowsItGoingCard()
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)

                Section("Pretend actions") {
                    Button("Save an entry (happy moment)") {
                        saveFailed = false
                        FeedbackKit.log(.happyMoment)
                    }
                    Button("Fail to save (error)") {
                        saveFailed = true
                        FeedbackKit.log(.error)
                    }
                }

                if saveFailed {
                    Section {
                        Text("Couldn't save your entry. Please try again.")
                            .foregroundStyle(.red)
                        ReportThisButton()
                    }
                }
            }
            .navigationTitle("Today")
        }
    }
}

struct SettingsView: View {
    var body: some View {
        NavigationStack {
            List {
                FeedbackSettingsSection()
                // Test controls: force eligibility, reset, see every counter.
                FeedbackDebugView()
            }
            .navigationTitle("Settings")
        }
    }
}
