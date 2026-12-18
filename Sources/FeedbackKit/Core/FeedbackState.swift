import Foundation

/// Something that happened in your app that FeedbackKit should know about.
public enum FeedbackEvent: String, Sendable, CaseIterable {
    /// The app came to the foreground. Log it once per launch: it starts a new
    /// session (clearing the error pause) and records the first-open date.
    case appOpened
    /// The user just finished something good, such as saving an entry.
    /// Counts the day toward ``FeedbackConfig/Thresholds/minHappyDays`` and may
    /// trigger the rating prompt.
    case happyMoment
    /// Something went wrong on screen (a failed save, a full disk). Nothing asks
    /// for a rating for the rest of this session.
    case error
    /// The user started a feedback email or a report outside FeedbackKit, such as
    /// your own "Report a wrong text". Pauses all asks for
    /// ``FeedbackConfig/Thresholds/quietDaysAfterFeedback`` days.
    /// FeedbackKit logs this itself when its own sheet opens an email.
    case feedbackStarted
}

/// The counters FeedbackKit keeps. Only dates and numbers: never user content.
public struct FeedbackState: Codable, Equatable, Sendable {
    public var firstOpenDate: Date?
    public var happyDayCount: Int = 0
    public var lastHappyDay: Date?
    public var lastReviewRequestDate: Date?
    public var lastReviewRequestVersion: String?
    public var lastFeedbackDate: Date?
    public var lastCardShownDate: Date?
    /// The card is on screen until the user closes it or taps a button.
    public var isCardActive: Bool = false
    public var cardDismissCount: Int = 0
    /// The user tapped a card button, or closed it too often: the card never returns.
    public var isCardRetired: Bool = false

    public init() {}
}

/// Where FeedbackKit keeps ``FeedbackState``.
public protocol FeedbackStore: AnyObject {
    func load() -> FeedbackState
    func save(_ state: FeedbackState)
}

/// Keeps the state as JSON under one UserDefaults key.
public final class UserDefaultsFeedbackStore: FeedbackStore {
    private let defaults: UserDefaults
    private let key: String

    public init(defaults: UserDefaults = .standard, key: String = "FeedbackKit.state") {
        self.defaults = defaults
        self.key = key
    }

    public func load() -> FeedbackState {
        guard let data = defaults.data(forKey: key),
              let state = try? JSONDecoder().decode(FeedbackState.self, from: data)
        else { return FeedbackState() }
        return state
    }

    public func save(_ state: FeedbackState) {
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: key)
        }
    }
}

/// Keeps the state in memory only. Handy for tests and previews.
public final class InMemoryFeedbackStore: FeedbackStore {
    public var state: FeedbackState
    public init(_ state: FeedbackState = FeedbackState()) { self.state = state }
    public func load() -> FeedbackState { state }
    public func save(_ state: FeedbackState) { self.state = state }
}
