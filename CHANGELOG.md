# Changelog

## 1.1.0 (2026-12-18)

- Spanish text. The localization test now checks every shipped language.
- DocC documentation (overview, getting started, the rules) and `.spi.yml` for Swift Package Index.
- The demo app accepts `-FeedbackKitForceEligible` as a launch argument.
- README with screenshots, a CI badge and "Why not just call requestReview?".
- CONTRIBUTING.md and issue templates, including one for new languages.

## 1.0.0 (2026-12-18)

First release.

- `FeedbackConfig` with support email, App Store ID, app name, timing thresholds and a kill switch.
- Rules engine driven by `FeedbackKit.log(.appOpened / .happyMoment / .error / .feedbackStarted)`, stored in UserDefaults.
- `.feedbackReviewPrompt()` for the system rating sheet, once per version, never after an error.
- `SendFeedbackRow`, `RateAppRow`, `FeedbackSettingsSection`, `FeedbackSheet`, `HowsItGoingCard`, `ReportThisButton` and `FeedbackDebugView`.
- English and Hindi text.
- Demo app and unit tests for every rule.
