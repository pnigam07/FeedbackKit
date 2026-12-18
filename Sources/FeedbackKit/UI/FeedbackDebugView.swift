import SwiftUI

/// Test controls for a developer settings page: force eligibility, reset the
/// counters, and see every counter and decision. Don't ship it to users.
public struct FeedbackDebugView: View {
    @ObservedObject private var kit = FeedbackKit.shared

    public init() {}

    public var body: some View {
        Section("FeedbackKit") {
            Toggle("Force eligible", isOn: Binding(
                get: { kit.config.debugForceEligible },
                set: { FeedbackKit.config.debugForceEligible = $0 }
            ))
            Toggle("Rating prompt on", isOn: Binding(
                get: { kit.config.isRatingPromptEnabled },
                set: { FeedbackKit.config.isRatingPromptEnabled = $0 }
            ))
            row("Review prompt", describe(kit.reviewDecision))
            row("Card", describe(kit.cardDecision))
            row("First open", kit.state.firstOpenDate.map(format) ?? "never")
            row("Happy days", "\(kit.state.happyDayCount)")
            row("Last ask", kit.state.lastReviewRequestDate.map(format) ?? "never")
            row("Last ask version", kit.state.lastReviewRequestVersion ?? "none")
            row("Last feedback", kit.state.lastFeedbackDate.map(format) ?? "never")
            row("Card shown", kit.state.lastCardShownDate.map(format) ?? "never")
            row("Card closes", "\(kit.state.cardDismissCount)\(kit.state.isCardRetired ? " (retired)" : "")")
            row("Error this session", kit.errorThisSession ? "yes" : "no")
            Button("Log happy moment") { FeedbackKit.log(.happyMoment) }
            Button("Log error") { FeedbackKit.log(.error) }
            Button("Reset rating state", role: .destructive) { FeedbackKit.reset() }
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        LabeledContent(title, value: value)
    }

    private func describe(_ decision: FeedbackDecision) -> String {
        switch decision {
        case .allowed: "allowed"
        case .blocked(let reason): "blocked: \(reason.rawValue)"
        }
    }

    private func format(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .shortened)
    }
}
