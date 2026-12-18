# ``FeedbackKit``

Polite App Store ratings and private feedback for SwiftUI apps.

## Overview

FeedbackKit asks for an App Store rating only at happy moments, gives people an easy
way to email you when something is wrong, and shows a small monthly "How's it going?"
card. It has no server, no analytics and no dependencies. It stores only dates and
counters in `UserDefaults`, and never puts user content in an email.

Set it up once at launch, tell it what happens in your app, and drop in the views:

```swift
FeedbackKit.configure(FeedbackConfig(
    appName: "My App",
    supportEmail: "support@example.com",
    appStoreID: "1234567890"
))

FeedbackKit.log(.happyMoment)   // the user finished something good
FeedbackKit.log(.error)         // you showed an error
```

See <doc:GettingStarted> for the full setup.

## Topics

### Essentials

- <doc:GettingStarted>
- <doc:TheRules>
- ``FeedbackKit/FeedbackKit``
- ``FeedbackConfig``
- ``FeedbackEvent``

### Rating prompt

- ``SwiftUICore/View/feedbackReviewPrompt()``

### Views

- ``FeedbackSettingsSection``
- ``SendFeedbackRow``
- ``RateAppRow``
- ``FeedbackSheet``
- ``HowsItGoingCard``
- ``ReportThisButton``
- ``FeedbackDebugView``

### Rules and state

- ``FeedbackRules``
- ``FeedbackDecision``
- ``FeedbackEngine``
- ``FeedbackState``
- ``FeedbackStore``
- ``UserDefaultsFeedbackStore``
- ``InMemoryFeedbackStore``

### Feedback email

- ``FeedbackEmail``
- ``FeedbackTopic``
- ``DeviceDetails``
