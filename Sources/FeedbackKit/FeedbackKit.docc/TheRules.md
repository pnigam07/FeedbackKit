# The rules

When the rating prompt and the card may appear.

## Rating prompt

After `FeedbackKit.log(.happyMoment)`, the prompt is requested only when all of these hold:

- ``FeedbackConfig/isRatingPromptEnabled`` is on.
- The app was first opened at least 7 days ago.
- Happy moments happened on at least 5 different days.
- It hasn't asked for this app version yet, and the last ask was at least 120 days ago.
- No feedback email or report was started in the last 14 days.
- No error was logged since the last `.appOpened`.
- The app hasn't paused prompts, and the card isn't showing or shown in the last 7 days.

The ``SwiftUICore/View/feedbackReviewPrompt()`` modifier then waits 2 seconds, checks
again, and asks only if its view is still on screen. Apple decides whether the sheet
appears and never tells the app, so every request counts as an ask. Opening the store
page from a button counts too.

## Card

``HowsItGoingCard`` uses the same base rules, plus: at most once every 30 days, never
within 7 days of a rating prompt, and never again after a button tap or three closes.
Once shown, it stays until the user closes it.

## Changing the numbers

Every number is in ``FeedbackConfig/Thresholds``. The pure rules live in
``FeedbackRules``, and ``FeedbackEngine`` takes an injectable clock, store and app
version for your own tests.
