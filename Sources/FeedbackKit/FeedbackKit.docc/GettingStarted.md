# Getting started

Add FeedbackKit to an app, log events, and place the views.

## Add the package

In Xcode choose **File > Add Package Dependencies…** and enter
`https://github.com/pnigam07/FeedbackKit.git`, or add it to `Package.swift`:

```swift
.package(url: "https://github.com/pnigam07/FeedbackKit.git", from: "1.0.0")
```

## Configure at launch

```swift
@main
struct MyApp: App {
    @Environment(\.scenePhase) private var scenePhase

    init() {
        FeedbackKit.configure(FeedbackConfig(
            appName: "My App",
            supportEmail: "support@example.com",
            appStoreID: "1234567890"
        ))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .feedbackReviewPrompt()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { FeedbackKit.log(.appOpened) }
        }
    }
}
```

Without an `appStoreID`, ``RateAppRow`` and the card's "Rate on the store" button are
hidden. The automatic rating prompt doesn't need it.

## Log what happens

- `FeedbackKit.log(.happyMoment)` after the user finishes something good.
- `FeedbackKit.log(.error)` when you show an error.
- `FeedbackKit.log(.feedbackStarted)` when your own report flow opens.
- Set `FeedbackKit.isPaused = true` on lock screens, during onboarding, or while
  recording, and back to `false` afterwards.

## Place the views

```swift
List {
    FeedbackSettingsSection()
}

HowsItGoingCard()      // top of your home screen

ReportThisButton()     // under an error message
```

## Test it

Add ``FeedbackDebugView`` to a developer settings list, or pass
`debugForceEligible: true` in ``FeedbackConfig``, to see the card and the rating sheet
without waiting a week. The rating sheet always shows in builds run from Xcode and
never in TestFlight; that is Apple's behaviour.
