import Foundation

/// Applies events to ``FeedbackState`` and answers the rules, with storage, clock
/// and version injected. ``FeedbackKit`` wraps one of these for the UI; tests use it directly.
public final class FeedbackEngine {
    public var config: FeedbackConfig {
        didSet { rules = FeedbackRules(config: config) }
    }
    public private(set) var rules: FeedbackRules
    public private(set) var state: FeedbackState
    /// An error was logged since the last `.appOpened`. Kept in memory only.
    public private(set) var errorThisSession = false
    /// Set by your app while it must not be interrupted (recording, onboarding, lock screen).
    public var isPaused = false

    private let store: FeedbackStore
    private let now: () -> Date
    private let calendar: Calendar
    private let appVersion: () -> String

    public init(
        config: FeedbackConfig,
        store: FeedbackStore,
        now: @escaping () -> Date = Date.init,
        calendar: Calendar = .current,
        appVersion: @escaping () -> String = { DeviceDetails.appVersion }
    ) {
        self.config = config
        self.rules = FeedbackRules(config: config)
        self.store = store
        self.now = now
        self.calendar = calendar
        self.appVersion = appVersion
        self.state = store.load()
    }

    // MARK: Events

    public func log(_ event: FeedbackEvent) {
        let date = now()
        switch event {
        case .appOpened:
            errorThisSession = false
            if state.firstOpenDate == nil { state.firstOpenDate = date }
        case .happyMoment:
            if state.firstOpenDate == nil { state.firstOpenDate = date }
            if let last = state.lastHappyDay, calendar.isDate(last, inSameDayAs: date) {
                break
            }
            state.happyDayCount += 1
            state.lastHappyDay = date
        case .error:
            errorThisSession = true
        case .feedbackStarted:
            state.lastFeedbackDate = date
        }
        persist()
    }

    // MARK: Decisions

    public func reviewDecision() -> FeedbackDecision {
        rules.reviewDecision(
            state: state, now: now(), appVersion: appVersion(),
            errorThisSession: errorThisSession, paused: isPaused
        )
    }

    public func cardDecision() -> FeedbackDecision {
        rules.cardDecision(
            state: state, now: now(),
            errorThisSession: errorThisSession, paused: isPaused
        )
    }

    // MARK: Recording what was shown

    /// Call right after asking the system for the rating sheet. Apple never says
    /// whether it appeared, so every request counts as an ask.
    public func recordReviewRequested() {
        state.lastReviewRequestDate = now()
        state.lastReviewRequestVersion = appVersion()
        persist()
    }

    /// The user opened the store page by hand: they already chose, so the
    /// automatic prompt skips this version.
    public func recordStorePageOpened() {
        state.lastReviewRequestVersion = appVersion()
        persist()
    }

    public func recordCardShown() {
        guard !state.isCardActive else { return }
        state.isCardActive = true
        state.lastCardShownDate = now()
        persist()
    }

    public func recordCardDismissed() {
        state.isCardActive = false
        state.cardDismissCount += 1
        if state.cardDismissCount >= config.thresholds.maxCardDismissals {
            state.isCardRetired = true
        }
        persist()
    }

    /// The user tapped "Rate on the store" or "Tell us": the card never returns.
    public func recordCardActionTaken() {
        state.isCardActive = false
        state.isCardRetired = true
        persist()
    }

    /// Clears every counter. For "Reset rating state" in debug menus.
    public func reset() {
        state = FeedbackState()
        errorThisSession = false
        persist()
    }

    private func persist() { store.save(state) }
}
