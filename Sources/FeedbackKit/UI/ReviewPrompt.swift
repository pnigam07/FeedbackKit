import SwiftUI
import StoreKit

extension View {
    /// Asks the system for the rating sheet after a happy moment, when every rule allows it.
    ///
    /// Attach it to the screens where happy moments happen (or to your root view).
    /// After `FeedbackKit.log(.happyMoment)`, it waits
    /// ``FeedbackConfig/Thresholds/happyMomentDelaySeconds``, checks the rules again and
    /// calls SwiftUI's `requestReview`. If the view leaves the screen first, nothing is asked.
    ///
    /// The system decides whether the sheet really appears (at most three times a year),
    /// and never tells the app, so every request counts as an ask.
    public func feedbackReviewPrompt() -> some View {
        modifier(ReviewPromptModifier())
    }
}

struct ReviewPromptModifier: ViewModifier {
    @ObservedObject private var kit = FeedbackKit.shared
    @Environment(\.requestReview) private var requestReview

    func body(content: Content) -> some View {
        content.task(id: kit.pendingReviewRequest) {
            guard let id = kit.pendingReviewRequest else { return }
            let delay = kit.config.thresholds.happyMomentDelaySeconds
            do {
                try await Task.sleep(for: .seconds(delay))
            } catch {
                // The view went away (or another request replaced this one): don't ask later.
                kit.cancelPendingReviewRequest(id)
                return
            }
            guard kit.takePendingReviewRequest(id) else { return }
            requestReview()
            kit.didRequestReview()
        }
    }
}
