import Foundation

/// Whether FeedbackKit may ask right now, and if not, why.
public enum FeedbackDecision: Equatable, Sendable {
    case allowed
    case blocked(BlockReason)

    public var isAllowed: Bool { self == .allowed }

    public enum BlockReason: String, Equatable, Sendable {
        /// ``FeedbackConfig/isRatingPromptEnabled`` is off.
        case disabled
        /// Your app paused prompts (recording, onboarding, lock screen...).
        case paused
        /// The app was first opened too recently, or never logged `.appOpened`.
        case tooNew
        /// Not enough different days with a happy moment yet.
        case notEnoughHappyDays
        /// The rating prompt already ran for this app version.
        case alreadyAskedThisVersion
        /// The rating prompt ran within the last `minDaysBetweenReviewRequests` days.
        case askedRecently
        /// The user started feedback or a report within the quiet period.
        case recentFeedback
        /// An error was logged in this session.
        case errorThisSession
        /// The card was shown recently, so the prompt waits (or the reverse).
        case tooCloseToOtherAsk
        /// The card was shown within `cardIntervalDays`.
        case cardShownRecently
        /// The user tapped a card button or closed it too often.
        case cardRetired
    }
}

/// The eligibility rules as pure functions of state, time and version.
/// Nothing here touches storage or UI, so every rule is unit-testable.
public struct FeedbackRules: Sendable {
    public var config: FeedbackConfig

    public init(config: FeedbackConfig) {
        self.config = config
    }

    private static let day: TimeInterval = 86_400

    private func days(_ count: Int) -> TimeInterval { TimeInterval(count) * Self.day }

    private func within(_ date: Date?, days count: Int, of now: Date) -> Bool {
        guard let date else { return false }
        return now.timeIntervalSince(date) < days(count)
    }

    /// Rules shared by the rating prompt and the card.
    private func baseDecision(
        state: FeedbackState, now: Date, errorThisSession: Bool, paused: Bool
    ) -> FeedbackDecision {
        let t = config.thresholds
        if !config.isRatingPromptEnabled { return .blocked(.disabled) }
        if paused { return .blocked(.paused) }
        if config.debugForceEligible { return .allowed }
        if errorThisSession { return .blocked(.errorThisSession) }
        guard let firstOpen = state.firstOpenDate,
              now.timeIntervalSince(firstOpen) >= days(t.minDaysSinceFirstOpen)
        else { return .blocked(.tooNew) }
        if state.happyDayCount < t.minHappyDays { return .blocked(.notEnoughHappyDays) }
        if within(state.lastFeedbackDate, days: t.quietDaysAfterFeedback, of: now) {
            return .blocked(.recentFeedback)
        }
        return .allowed
    }

    /// May the system rating prompt be requested now?
    public func reviewDecision(
        state: FeedbackState,
        now: Date,
        appVersion: String,
        errorThisSession: Bool = false,
        paused: Bool = false
    ) -> FeedbackDecision {
        let base = baseDecision(state: state, now: now, errorThisSession: errorThisSession, paused: paused)
        guard base.isAllowed, !config.debugForceEligible else { return base }
        let t = config.thresholds
        if state.lastReviewRequestVersion == appVersion { return .blocked(.alreadyAskedThisVersion) }
        if within(state.lastReviewRequestDate, days: t.minDaysBetweenReviewRequests, of: now) {
            return .blocked(.askedRecently)
        }
        if state.isCardActive || within(state.lastCardShownDate, days: t.cardGapFromReviewDays, of: now) {
            return .blocked(.tooCloseToOtherAsk)
        }
        return .allowed
    }

    /// May the "How's it going?" card be shown now?
    /// An active card (shown, not yet closed) stays allowed so it doesn't vanish
    /// when the user leaves the screen and comes back.
    public func cardDecision(
        state: FeedbackState,
        now: Date,
        errorThisSession: Bool = false,
        paused: Bool = false
    ) -> FeedbackDecision {
        if !config.isRatingPromptEnabled { return .blocked(.disabled) }
        if state.isCardRetired && !config.debugForceEligible { return .blocked(.cardRetired) }
        if state.isCardActive { return paused ? .blocked(.paused) : .allowed }
        let base = baseDecision(state: state, now: now, errorThisSession: errorThisSession, paused: paused)
        guard base.isAllowed, !config.debugForceEligible else { return base }
        let t = config.thresholds
        if within(state.lastCardShownDate, days: t.cardIntervalDays, of: now) {
            return .blocked(.cardShownRecently)
        }
        if within(state.lastReviewRequestDate, days: t.cardGapFromReviewDays, of: now) {
            return .blocked(.tooCloseToOtherAsk)
        }
        return .allowed
    }
}
