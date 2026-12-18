# Changelog

## 1.0.0 (2026-12-18)

First release.

- `FeedbackConfig` with support email, App Store ID, app name, timing thresholds and a kill switch.
- Rules engine driven by `FeedbackKit.log(.appOpened / .happyMoment / .error / .feedbackStarted)`, stored in UserDefaults.
- `.feedbackReviewPrompt()` for the system rating sheet, once per version, never after an error.
- `SendFeedbackRow`, `RateAppRow`, `FeedbackSettingsSection`, `FeedbackSheet`, `HowsItGoingCard`, `ReportThisButton` and `FeedbackDebugView`.
- English and Hindi text.
- Demo app and unit tests for every rule.
