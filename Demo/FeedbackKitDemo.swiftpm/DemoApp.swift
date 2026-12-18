import SwiftUI
import FeedbackKit

@main
struct DemoApp: App {
    @Environment(\.scenePhase) private var scenePhase

    init() {
        FeedbackKit.configure(FeedbackConfig(
            appName: "Demo Diary",
            supportEmail: "feedback@example.com",
            appStoreID: "1234567890",
            extraDeviceDetails: { ["Dark mode: system"] },
            // Turn this on (or launch with -FeedbackKitForceEligible) to see the card
            // and the rating sheet straight away.
            debugForceEligible: ProcessInfo.processInfo.arguments.contains("-FeedbackKitForceEligible")
        ))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                // The rating sheet may appear on any screen below this one.
                .feedbackReviewPrompt()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { FeedbackKit.log(.appOpened) }
        }
    }
}
