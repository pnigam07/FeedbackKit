import Foundation
import Combine

/// The entry point. Configure it once, log events, and drop in the SwiftUI pieces.
///
/// ```swift
/// FeedbackKit.configure(FeedbackConfig(appName: "My App", supportEmail: "me@example.com"))
/// FeedbackKit.log(.appOpened)      // on launch
/// FeedbackKit.log(.happyMoment)    // after the user finishes something good
/// FeedbackKit.log(.error)          // when an error is shown
/// ```
@MainActor
public final class FeedbackKit: ObservableObject {

    /// The instance the SwiftUI pieces use.
    public static let shared = FeedbackKit()

    /// A copy of the counters, published so views refresh when they change.
    @Published public private(set) var state: FeedbackState

    /// Set when a happy moment made the rating prompt eligible. The
    /// `.feedbackReviewPrompt()` modifier waits, checks again and asks.
    @Published public private(set) var pendingReviewRequest: UUID?

    public private(set) var engine: FeedbackEngine

    public init(engine: FeedbackEngine? = nil) {
        let engine = engine ?? FeedbackEngine(
            config: FeedbackConfig(appName: "", supportEmail: ""),
            store: UserDefaultsFeedbackStore()
        )
        self.engine = engine
        self.state = engine.state
    }

    // MARK: Static API

    /// Sets up FeedbackKit. Call once at launch, before logging events.
    /// - Parameters:
    ///   - config: your app's settings.
    ///   - store: where to keep the counters. Defaults to UserDefaults
    ///     under ``FeedbackConfig/storageKey``.
    public static func configure(_ config: FeedbackConfig, store: FeedbackStore? = nil) {
        shared.configure(config, store: store)
    }

    /// Tells FeedbackKit something happened. See ``FeedbackEvent``.
    public static func log(_ event: FeedbackEvent) {
        shared.log(event)
    }

    /// The current configuration. Changing it (for example the kill switch) applies at once.
    public static var config: FeedbackConfig {
        get { shared.engine.config }
        set { shared.engine.config = newValue; shared.refresh() }
    }

    /// Set to `true` while the app must not be interrupted: on lock or PIN screens,
    /// while recording, scanning or typing, during onboarding, backup or restore.
    public static var isPaused: Bool {
        get { shared.engine.isPaused }
        set {
            shared.engine.isPaused = newValue
            if newValue { shared.pendingReviewRequest = nil }
            shared.refresh()
        }
    }

    /// Clears all counters. For debug menus.
    public static func reset() {
        shared.engine.reset()
        shared.pendingReviewRequest = nil
        shared.refresh()
    }

    // MARK: Instance API

    public func configure(_ config: FeedbackConfig, store: FeedbackStore? = nil) {
        engine = FeedbackEngine(
            config: config,
            store: store ?? UserDefaultsFeedbackStore(key: config.storageKey)
        )
        pendingReviewRequest = nil
        refresh()
    }

    public func log(_ event: FeedbackEvent) {
        engine.log(event)
        switch event {
        case .happyMoment:
            if engine.reviewDecision().isAllowed {
                pendingReviewRequest = UUID()
            }
        case .error, .feedbackStarted:
            pendingReviewRequest = nil
        case .appOpened:
            break
        }
        refresh()
    }

    public var config: FeedbackConfig { engine.config }
    public var reviewDecision: FeedbackDecision { engine.reviewDecision() }
    public var cardDecision: FeedbackDecision { engine.cardDecision() }
    public var errorThisSession: Bool { engine.errorThisSession }

    // MARK: Used by the SwiftUI pieces

    func takePendingReviewRequest(_ id: UUID) -> Bool {
        guard pendingReviewRequest == id else { return false }
        pendingReviewRequest = nil
        return engine.reviewDecision().isAllowed
    }

    func cancelPendingReviewRequest(_ id: UUID) {
        if pendingReviewRequest == id { pendingReviewRequest = nil }
    }

    func didRequestReview() { engine.recordReviewRequested(); refresh() }
    func didOpenStorePage() { engine.recordStorePageOpened(); refresh() }
    func cardShown() { engine.recordCardShown(); refresh() }
    func cardDismissed() { engine.recordCardDismissed(); refresh() }
    func cardActionTaken() { engine.recordCardActionTaken(); refresh() }

    func text(_ key: String) -> String { L10n.string(key, language: config.languageCode) }
    func text(_ key: String, _ arg: String) -> String {
        L10n.format(key, language: config.languageCode, arg)
    }

    private func refresh() {
        if state != engine.state { state = engine.state }
        objectWillChange.send()
    }
}
