# Contributing to FeedbackKit

Thanks for helping. FeedbackKit is small on purpose, so the bar for new features is
"does this help apps ask for ratings and feedback more politely?"

## Before you start

- For a bug, open an issue with the steps to reproduce it and what you expected.
- For a new feature, open an issue first so we can agree on the shape before you write code.
- FeedbackKit has no dependencies, no server and no analytics. Changes that add any of
  these won't be merged.

## Running the tests

```bash
swift test
```

To check the iOS build too:

```bash
xcodebuild -scheme FeedbackKit -destination 'generic/platform=iOS Simulator' build
```

The demo app in `Demo/FeedbackKitDemo.swiftpm` opens in Xcode and runs on a simulator.

## Adding a language

This is the easiest way to contribute.

1. Copy `Sources/FeedbackKit/Resources/en.lproj/` to a folder named after the language
   code, for example `fr.lproj/`.
2. Translate every value in `Localizable.strings`. Keep the keys and the `%@` placeholders
   exactly as they are.
3. Add the code to `L10n.supportedLanguages` in `Sources/FeedbackKit/Core/Localization.swift`.
4. Run `swift test`. A test fails if any key is missing, extra, or the language isn't listed.
5. Add the language to the badge and the Languages section in `README.md`.

Please keep the tone friendly and short, like the English text. If you're not a native
speaker, say so in the pull request so someone can review it.

## Pull requests

- Keep each pull request to one change, with a clear title.
- Add or update tests for any change to the rules in `FeedbackRules` or `FeedbackEngine`.
- Make sure `swift test` passes. CI runs it on every push.
- Never put user content in the feedback email or the stored state.

## License

By contributing, you agree that your contributions are licensed under the MIT License.
