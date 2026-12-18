import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// The "Send feedback" sheet: an optional topic, a switch for app and device
/// details (shown in full), and "Open email". The user writes and sends the
/// email in their own mail app; nothing is sent automatically.
public struct FeedbackSheet: View {
    @ObservedObject private var kit = FeedbackKit.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var topic: FeedbackTopic?
    @State private var includeDetails = true
    @State private var showMailComposer = false
    @State private var showNoMail = false
    @State private var copied = false
    @State private var showThanks = false

    /// - Parameter topic: a topic to start with, such as `.problem` for "Report this".
    public init(topic: FeedbackTopic? = nil) {
        _topic = State(initialValue: topic)
    }

    private var detailLines: [String] { FeedbackEmail.detailLines(config: kit.config) }

    private var email: FeedbackEmail {
        FeedbackEmail(
            config: kit.config,
            topic: topic,
            detailLines: includeDetails ? detailLines : [],
            detailsHeading: kit.text("email.detailsHeading")
        )
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section(kit.text("sheet.topicPrompt")) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 8)], spacing: 8) {
                        ForEach(FeedbackTopic.allCases) { item in
                            topicChip(item)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    Toggle(kit.text("sheet.includeDetails"), isOn: $includeDetails)
                    if includeDetails {
                        Text(detailLines.joined(separator: "\n"))
                            .font(.footnote.monospaced())
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                } footer: {
                    Text(kit.text("sheet.detailsFooter"))
                }

                Section {
                    Button(action: openEmail) {
                        Label(kit.text("sheet.openEmail"), systemImage: "envelope")
                    }
                } footer: {
                    Text(kit.text("row.footer"))
                }

                if showNoMail {
                    Section {
                        Text(kit.text("noMail.message", kit.config.supportEmail))
                            .textSelection(.enabled)
                        Button(copied ? kit.text("noMail.copied") : kit.text("noMail.copy")) {
                            copyToPasteboard(kit.config.supportEmail)
                            copied = true
                        }
                    }
                }
            }
            .navigationTitle(kit.text("sheet.title"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(kit.text("sheet.cancel")) { dismiss() }
                }
            }
        }
        #if canImport(MessageUI) && os(iOS)
        .sheet(isPresented: $showMailComposer) {
            MailComposeView(email: email) { sent in
                showMailComposer = false
                if sent { showThanks = true } else { dismiss() }
            }
            .ignoresSafeArea()
        }
        #endif
        .alert(kit.text("sheet.thanks"), isPresented: $showThanks) {
            Button(kit.text("sheet.done")) { dismiss() }
        }
    }

    private func topicChip(_ item: FeedbackTopic) -> some View {
        let selected = topic == item
        return Button {
            topic = selected ? nil : item
        } label: {
            Text(kit.text(item.localizationKey))
                .font(.subheadline)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 36)
                .padding(.horizontal, 8)
                .background(
                    Capsule().fill(selected ? Color.accentColor : Color.secondary.opacity(0.12))
                )
                .foregroundStyle(selected ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func openEmail() {
        kit.log(.feedbackStarted)
        #if canImport(MessageUI) && os(iOS)
        if MailComposeView.canSendMail {
            showMailComposer = true
            return
        }
        #endif
        guard let url = email.mailtoURL else {
            showNoMail = true
            return
        }
        openURL(url) { accepted in
            if accepted { dismiss() } else { showNoMail = true }
        }
    }

    private func copyToPasteboard(_ text: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }
}

#if canImport(MessageUI) && os(iOS)
import MessageUI

/// Wraps `MFMailComposeViewController`. Reports `true` only when Mail says the message was sent.
struct MailComposeView: UIViewControllerRepresentable {
    let email: FeedbackEmail
    let onFinish: (Bool) -> Void

    static var canSendMail: Bool { MFMailComposeViewController.canSendMail() }

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let controller = MFMailComposeViewController()
        controller.mailComposeDelegate = context.coordinator
        controller.setToRecipients([email.recipient])
        controller.setSubject(email.subject)
        controller.setMessageBody(email.body, isHTML: false)
        return controller
    }

    func updateUIViewController(_ controller: MFMailComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let onFinish: (Bool) -> Void
        init(onFinish: @escaping (Bool) -> Void) { self.onFinish = onFinish }

        func mailComposeController(
            _ controller: MFMailComposeViewController,
            didFinishWith result: MFMailComposeResult,
            error: Error?
        ) {
            onFinish(result == .sent)
        }
    }
}
#endif
