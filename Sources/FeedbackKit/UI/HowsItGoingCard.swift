import SwiftUI

/// A small, closable "How's <App> working for you?" card with two equal buttons,
/// "Rate on the store" and "Tell us".
///
/// Place it at the top of your home screen. It shows itself only when the rules allow
/// (about once a month, never near a rating prompt) and stops for good after a button
/// tap or three closes. There is deliberately no "Do you like the app?" question first:
/// both buttons are shown to everyone, as Apple and Google require.
public struct HowsItGoingCard: View {
    @ObservedObject private var kit = FeedbackKit.shared
    @Environment(\.openURL) private var openURL
    @State private var showFeedback = false

    public init() {}

    public var body: some View {
        if kit.cardDecision.isAllowed || showFeedback {
            card
                .onAppear { kit.cardShown() }
                .sheet(isPresented: $showFeedback, onDismiss: { kit.cardActionTaken() }) {
                    FeedbackSheet()
                }
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Text(kit.text("card.title", kit.config.appName))
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button {
                    kit.cardDismissed()
                } label: {
                    Image(systemName: "xmark")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(6)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(kit.text("card.close"))
            }

            HStack(spacing: 10) {
                if let url = kit.config.writeReviewURL {
                    Button {
                        kit.didOpenStorePage()
                        kit.cardActionTaken()
                        openURL(url)
                    } label: {
                        Text(kit.text("card.rate")).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                Button {
                    showFeedback = true
                } label: {
                    Text(kit.text("card.tellUs")).frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.secondary.opacity(0.1)))
        .accessibilityElement(children: .contain)
    }
}
