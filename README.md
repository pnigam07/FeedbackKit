# FeedbackKit

Polite ratings and private feedback for SwiftUI apps.

FeedbackKit asks for an App Store rating only at happy moments, gives people an easy
way to email you when something is wrong, and shows a small monthly "How's it going?"
card. It has no server, no analytics and no outside dependencies, and it never puts
user content in an email.

- **Rating prompt** using Apple's own `requestReview`, at most once per app version,
  only after a happy moment, and never after an error.
- **Send feedback** sheet that opens the user's own mail app with app and device
  details the user can see, edit or switch off.
- **"How's it going?" card** with *Rate on the store* and *Tell us* side by side,
  about once a month, closable, and gone for good after a tap or three closes.
- **Report this** button for error messages, so complaints reach you, not the store.
- English and Hindi built in; iOS 17 and later; MIT licensed.

## Installation

Add the package in Xcode with **File → Add Package Dependencies…** and the URL:

```
https://github.com/pnigam07/FeedbackKit.git
```

Or in `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/pnigam07/FeedbackKit.git", from: "1.0.0")
],
targets: [
    .target(name: "MyApp", dependencies: ["FeedbackKit"])
]
```

## Quick start

```swift
import SwiftUI
import FeedbackKit

@main
struct MyApp: App {
    @Environment(\.scenePhase) private var scenePhase

    init() {
        FeedbackKit.configure(FeedbackConfig(
            appName: "My App",
            supportEmail: "support@example.com",
            appStoreID: "1234567890"          // for the write-review link
        ))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .feedbackReviewPrompt()      // shows the system rating sheet when allowed
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { FeedbackKit.log(.appOpened) }
        }
    }
}
```

Then tell FeedbackKit what happens in your app:

```swift
FeedbackKit.log(.happyMoment)   // the user saved an entry, finished a goal...
FeedbackKit.log(.error)         // you showed an error: no asks for the rest of the session
FeedbackKit.isPaused = true     // on lock screens, while recording, during onboarding
FeedbackKit.isPaused = false
```

And drop in the views:

```swift
// Settings
List {
    FeedbackSettingsSection()            // "Send feedback" + "Rate My App" + privacy footer
}

// Home screen
HowsItGoingCard()                        // shows itself only when the rules allow

// Under an error message
ReportThisButton()                       // opens the feedback sheet on "Something's not working"
```

You can also use `SendFeedbackRow()`, `RateAppRow()` and `FeedbackSheet(topic:)` on their own.

## The rules

The automatic rating prompt runs only when **all** of these are true:

| Rule | Default |
| --- | --- |
| The kill switch `isRatingPromptEnabled` is on | on |
| The app was first opened at least this long ago | 7 days |
| Happy moments happened on at least this many different days | 5 days |
| Not asked yet for this app version | once per version |
| Last ask was at least this long ago | 120 days |
| No feedback email or report started recently | 14 days |
| No error logged in this session | until next `.appOpened` |
| The app hasn't paused prompts (`FeedbackKit.isPaused`) | not paused |
| The card isn't showing and wasn't shown recently | 7 days |

After a happy moment, FeedbackKit waits 2 seconds, checks every rule again and asks
only if the screen is still there. Apple decides whether the sheet really appears (at
most three times a year) and never tells the app, so every request counts as an ask.
Tapping the "Rate" row or card button counts too: the user already chose.

The card uses the same base rules, plus: at most once every 30 days, never within a
week of a rating prompt, and never again after a button tap or three closes. Once
shown, it stays until the user closes it.

Every number is configurable:

```swift
var config = FeedbackConfig(appName: "My App", supportEmail: "support@example.com")
config.thresholds = .init(
    minDaysSinceFirstOpen: 7,
    minHappyDays: 5,
    minDaysBetweenReviewRequests: 120,
    quietDaysAfterFeedback: 14,
    cardIntervalDays: 30,
    cardGapFromReviewDays: 7,
    maxCardDismissals: 3,
    happyMomentDelaySeconds: 2
)
```

If you have your own report flow (for example "Report a wrong text"), log
`FeedbackKit.log(.feedbackStarted)` when it opens, so the quiet period applies.

## Why there is no "Do you like the app?" question

FeedbackKit never asks how someone feels before showing the rating sheet, and the card
shows both buttons to everyone. Routing happy users to the store and unhappy ones to
email is against
[App Store Review Guideline 5.6.1](https://developer.apple.com/app-store/review/guidelines/#5.6.1)
and Google Play's in-app review policy. Buttons open the App Store's write-review page
and never call `requestReview`, as
[Apple's guidance](https://developer.apple.com/design/human-interface-guidelines/ratings-and-reviews)
advises.

## Privacy

- Nothing is sent automatically. The user writes and sends every email in their own
  mail app (`MFMailComposeViewController`, then `mailto:`, then a copyable address).
- The email holds only what the sheet shows: app name, version and build, OS version,
  device model, app language, and any `extraDeviceDetails` lines you add. The user can
  switch the details off or delete any line.
- Never put user content in `extraDeviceDetails`. Feature flags ("Dark mode: on") are fine.
- FeedbackKit stores only dates and counters in `UserDefaults`, and never learns
  whether someone rated. Your App Store privacy label can stay "Data Not Collected".

## Languages

FeedbackKit ships English and Hindi. It follows the system language, or set
`languageCode: "hi"` in `FeedbackConfig` if your app has its own language picker.
To add a language, add `Sources/FeedbackKit/Resources/<code>.lproj/Localizable.strings`
with every key from the English file; a unit test checks nothing is missing.

## Testing in your app

- The rating sheet always appears in development builds run from Xcode, and never in
  TestFlight. That is Apple's behaviour.
- Add `FeedbackDebugView()` to a developer settings list to force eligibility, turn
  the prompt off, log events, reset the counters and see why each ask is blocked.
- `FeedbackConfig(debugForceEligible: true)` skips the timing rules.
- `FeedbackEngine` takes an injectable clock, store and app version, so you can unit
  test your own logic against the same rules.

## Demo

`Demo/FeedbackKitDemo.swiftpm` is a small app with a pretend Today screen and Settings.
Open the folder in Xcode, pick an iPhone simulator and run. Switch on **Force eligible**
in Settings to see the card and the rating sheet straight away.

## Running the tests

```bash
swift test
```

## License

MIT. See [LICENSE](LICENSE).
