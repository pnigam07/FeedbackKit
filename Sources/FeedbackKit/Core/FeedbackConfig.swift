import Foundation

/// Everything FeedbackKit needs to know about your app.
///
/// Create one at launch and pass it to ``FeedbackKit/configure(_:store:)-type.method``:
///
/// ```swift
/// FeedbackKit.configure(FeedbackConfig(
///     appName: "Trivani Diary",
///     supportEmail: "support@example.com",
///     appStoreID: "1234567890"
/// ))
/// ```
public struct FeedbackConfig: Sendable {

    /// The name shown in the card ("How's Trivani Diary working for you?"),
    /// the rate row and the email subject.
    public var appName: String

    /// The address that "Send feedback" and "Report this" write to.
    public var supportEmail: String

    /// The numeric App Store ID, used for the "write a review" link.
    /// When `nil`, the rate row and the card's "Rate on the store" button are hidden.
    public var appStoreID: String?

    /// Kill switch for the automatic rating prompt and the "How's it going?" card.
    /// When `false`, neither shows; the manual rate row and Send feedback keep working.
    public var isRatingPromptEnabled: Bool

    /// The timing rules. The defaults follow Apple's guidance and the Trivani Diary PRD.
    public var thresholds: Thresholds

    /// Extra lines for the device details in the feedback email, such as
    /// `"Sangam: on"`. Never return user content here.
    public var extraDeviceDetails: @Sendable () -> [String]

    /// A language code (`"en"`, `"hi"`) that forces FeedbackKit's own text into that
    /// language, for apps with an in-app language picker. `nil` follows the system.
    public var languageCode: String?

    /// Makes every rule pass, for testing the prompt and card in development builds.
    public var debugForceEligible: Bool

    /// The UserDefaults key under which FeedbackKit keeps its counters.
    public var storageKey: String

    public init(
        appName: String,
        supportEmail: String,
        appStoreID: String? = nil,
        isRatingPromptEnabled: Bool = true,
        thresholds: Thresholds = Thresholds(),
        extraDeviceDetails: @escaping @Sendable () -> [String] = { [] },
        languageCode: String? = nil,
        debugForceEligible: Bool = false,
        storageKey: String = "FeedbackKit.state"
    ) {
        self.appName = appName
        self.supportEmail = supportEmail
        self.appStoreID = appStoreID
        self.isRatingPromptEnabled = isRatingPromptEnabled
        self.thresholds = thresholds
        self.extraDeviceDetails = extraDeviceDetails
        self.languageCode = languageCode
        self.debugForceEligible = debugForceEligible
        self.storageKey = storageKey
    }

    /// The link that opens the App Store straight on the "Write a Review" page.
    public var writeReviewURL: URL? {
        guard let appStoreID, !appStoreID.isEmpty else { return nil }
        return URL(string: "https://apps.apple.com/app/id\(appStoreID)?action=write-review")
    }

    /// Timing rules for the rating prompt and the card. All values are in days
    /// unless the name says otherwise.
    public struct Thresholds: Sendable, Equatable {
        /// Days since the app was first opened before anything may ask.
        public var minDaysSinceFirstOpen: Int
        /// Different days with at least one happy moment before anything may ask.
        public var minHappyDays: Int
        /// Days between two automatic rating prompts (also limited to one per app version).
        public var minDaysBetweenReviewRequests: Int
        /// Quiet days after the user starts a feedback email or a report.
        public var quietDaysAfterFeedback: Int
        /// Days between two showings of the "How's it going?" card.
        public var cardIntervalDays: Int
        /// The card and the rating prompt never come within this many days of each other.
        public var cardGapFromReviewDays: Int
        /// The card stops for good after this many closes.
        public var maxCardDismissals: Int
        /// Seconds to wait on the happy screen before asking.
        public var happyMomentDelaySeconds: Double

        public init(
            minDaysSinceFirstOpen: Int = 7,
            minHappyDays: Int = 5,
            minDaysBetweenReviewRequests: Int = 120,
            quietDaysAfterFeedback: Int = 14,
            cardIntervalDays: Int = 30,
            cardGapFromReviewDays: Int = 7,
            maxCardDismissals: Int = 3,
            happyMomentDelaySeconds: Double = 2
        ) {
            self.minDaysSinceFirstOpen = minDaysSinceFirstOpen
            self.minHappyDays = minHappyDays
            self.minDaysBetweenReviewRequests = minDaysBetweenReviewRequests
            self.quietDaysAfterFeedback = quietDaysAfterFeedback
            self.cardIntervalDays = cardIntervalDays
            self.cardGapFromReviewDays = cardGapFromReviewDays
            self.maxCardDismissals = maxCardDismissals
            self.happyMomentDelaySeconds = happyMomentDelaySeconds
        }
    }
}
