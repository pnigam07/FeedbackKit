# FeedbackKit

**Polite App Store ratings and private feedback for SwiftUI apps.**

[![CI](https://github.com/pnigam07/FeedbackKit/actions/workflows/ci.yml/badge.svg)](https://github.com/pnigam07/FeedbackKit/actions/workflows/ci.yml)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-blue)
![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-orange)
![Swift Package Manager](https://img.shields.io/badge/SPM-compatible-brightgreen)
![Zero dependencies](https://img.shields.io/badge/dependencies-0-success)
![Languages](https://img.shields.io/badge/languages-EN%20%7C%20HI%20%7C%20ES-orange)
[![License: MIT](https://img.shields.io/badge/license-MIT-lightgrey)](LICENSE)

FeedbackKit asks for an App Store rating only at happy moments, gives people an easy way
to email you when something is wrong, and shows a small monthly **"How's it going?"** card.
No server, no analytics, no outside dependencies. It stores only dates and counters on
the device, so your App Store privacy label can stay **Data Not Collected**.

<table>
  <tr>
    <th>"How's it going?" card</th>
    <th>Send feedback sheet</th>
    <th>Settings section</th>
  </tr>
  <tr>
    <td><img src="Assets/card-light.png" alt="The How's it going card with Rate on the store and Tell us buttons" width="240"></td>
    <td><img src="Assets/sheet-light.png" alt="The Send feedback sheet with topics and the device details shown in full" width="240"></td>
    <td><img src="Assets/settings-light.png" alt="The Help and feedback section in Settings, with the debug panel below it" width="240"></td>
  </tr>
  <tr>
    <td><img src="Assets/card-dark.png" alt="The card in dark mode" width="240"></td>
    <td><img src="Assets/sheet-dark.png" alt="The feedback sheet in dark mode" width="240"></td>
    <td><img src="Assets/settings-dark.png" alt="The Settings section in dark mode" width="240"></td>
  </tr>
</table>

<sub>Screenshots from the demo app in this repo, on the iOS simulator.</sub>

## Features

- **Well-timed rating prompts.** Uses Apple's own `requestReview`, at most once per app
  version, only after a happy moment, and never after an error in the same session.
- **Private feedback by email.** The sheet shows the exact app and device details that will
  go in the email. The user can switch them off, and edit or delete any line in their mail
  app before sending.
- **A "How's it going?" card** with *Rate on the store* and *Tell us* side by side: about
  once a month, closable, and gone for good after a tap or three closes.
- **`ReportThisButton`** for error messages, so complaints reach your inbox instead of the
  App Store.
- **Built for testing.** A debug panel shows why each ask is blocked, and the rules engine
  takes an injectable clock and store.
- **English, Hindi and Spanish** built in. iOS 17+, MIT licensed, zero dependencies.

## Why not just call `requestReview`?

You can, and FeedbackKit does exactly that in the end. The hard part is *when*:

- Apple shows the sheet **at most three times a year** per user, whatever you call, and
  never tells you whether it appeared. Calls at the wrong moment use up those chances.
- Apple's guidance is to ask after the user has done something worthwhile, not on launch,
  not in the middle of a task, and not from a button.
- Asking right after something went wrong is the fastest way to a one-star review.

FeedbackKit keeps the small amount of state needed to get this right: first-open date,
happy days, last ask and app version, recent feedback, errors this session. It turns that
into one yes-or-no answer, and tells you why when the answer is no.

## Installation

In Xcode choose **File > Add Package Dependencies…** and enter:

```
https://github.com/pnigam07/FeedbackKit.git
```

Or add it to `Package.swift`:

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

Without an `appStoreID`, the "Rate My App" row and the card's *Rate on the store* button are
hidden. The automatic rating prompt doesn't need it.

Then tell FeedbackKit what happens in your app:

```swift
FeedbackKit.log(.happyMoment)       // the user saved an entry, finished a goal...
FeedbackKit.log(.error)             // you showed an error: no asks for the rest of the session
FeedbackKit.log(.feedbackStarted)   // your own report flow opened: quiet for 14 days
FeedbackKit.isPaused = true         // on lock screens, while recording, during onboarding
FeedbackKit.isPaused = false
```

And drop in the views:

```swift
// Settings
List {
    FeedbackSettingsSection()       // "Send feedback" + "Rate My App" + privacy footer
}

// Home screen
HowsItGoingCard()                   // shows itself only when the rules allow

// Under an error message
ReportThisButton()                  // opens the feedback sheet on "Something's not working"
```

You can also use `SendFeedbackRow()`, `RateAppRow()` and `FeedbackSheet(topic:)` on their own.

## The rules

The automatic rating prompt runs only when **all** of these are true:

| Rule | Default |
| :--- | :--- |
| The kill switch `isRatingPromptEnabled` is on | on |
| The app was first opened at least this long ago | 7 days |
| Happy moments happened on at least this many different days | 5 days |
| Not asked yet for this app version | once per version |
| The last ask was at least this long ago | 120 days |
| No feedback email or report started recently | 14 days |
| No error logged in this session | until the next `.appOpened` |
| The app hasn't paused prompts (`FeedbackKit.isPaused`) | not paused |
| The card isn't showing and wasn't shown recently | 7 days |

After a happy moment, `.feedbackReviewPrompt()` waits 2 seconds, checks every rule again,
and asks only if its view is still on screen. Apple decides whether the sheet really
appears and never tells the app, so every request counts as an ask. Opening the store page
from the rate row or the card counts too: the user already chose.

The card uses the same base rules, plus: at most once every 30 days, never within a week
of a rating prompt, and never again after a button tap or three closes. Once shown, it
stays until the user closes it.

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

## Follows Apple's review guidelines

FeedbackKit never asks how someone feels before showing the rating sheet, and the card shows
both buttons to everyone. Sending happy users to the store and unhappy ones to email is
discouraged by
[App Store Review Guideline 5.6.1](https://developer.apple.com/app-store/review/guidelines/#5.6.1)
and Google Play's in-app review policy. Buttons open the App Store's write-review page and
never call `requestReview`, as
[Apple's guidance on ratings and reviews](https://developer.apple.com/design/human-interface-guidelines/ratings-and-reviews)
advises.

## Privacy

- Nothing is sent automatically. The user writes and sends every email in their own mail app.
  FeedbackKit tries the in-app mail sheet (`MFMailComposeViewController`), then a `mailto:`
  link, then shows the address with a Copy button.
- The email holds only what the sheet shows: app name, version and build, OS version, device
  model, app language, and any `extraDeviceDetails` lines you add.
- Never put user content in `extraDeviceDetails`. Feature flags ("Dark mode: on") are fine.
- FeedbackKit stores only dates and counters in `UserDefaults`, and never learns whether
  someone rated.

## Languages

FeedbackKit ships English, Hindi and Spanish. It follows the system language, or set
`languageCode: "hi"` in `FeedbackConfig` if your app has its own language picker.

Adding a language is a great first contribution: see [CONTRIBUTING.md](CONTRIBUTING.md).

## Requirements

- iOS 17 or later. (macOS 14 is listed in `Package.swift` so the tests run with `swift test`.)
- Swift 5.9 or later. The package builds cleanly in Swift 6 language mode too.
- The public API is `@MainActor`, as SwiftUI views are.

## Testing in your app

- The rating sheet always appears in builds run from Xcode, and never in TestFlight. That
  is Apple's behaviour.
- Add `FeedbackDebugView()` to a developer settings list to force eligibility, turn the
  prompt off, log events, reset the counters and see why each ask is blocked.
- `FeedbackConfig(debugForceEligible: true)` skips the timing rules.
- `FeedbackEngine` takes an injectable clock, store and app version, so you can unit test
  your own logic against the same rules.

## Documentation

The package includes DocC documentation with a getting-started guide and the full rules.
In Xcode choose **Product > Build Documentation**.

## Demo

`Demo/FeedbackKitDemo.swiftpm` is a small app with a pretend Today screen and Settings.
Open the folder in Xcode, pick an iPhone simulator and run. Switch on **Force eligible** in
Settings, or launch with the argument `-FeedbackKitForceEligible`, to see the card and the
rating sheet straight away.

## Running the tests

```bash
swift test
```

## Contributing

Issues and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT. See [LICENSE](LICENSE).
