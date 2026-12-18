import SwiftUI

/// A "Send feedback" row for a Settings list. Opens ``FeedbackSheet``.
public struct SendFeedbackRow: View {
    @ObservedObject private var kit = FeedbackKit.shared
    @State private var showSheet = false

    public init() {}

    public var body: some View {
        Button {
            showSheet = true
        } label: {
            Label(kit.text("row.sendFeedback"), systemImage: "envelope")
        }
        .sheet(isPresented: $showSheet) { FeedbackSheet() }
    }
}

/// A "Rate <App>" row that opens the App Store's write-review page.
/// It never calls the in-app review API, as Apple advises for buttons.
/// Hidden when ``FeedbackConfig/appStoreID`` is not set.
public struct RateAppRow: View {
    @ObservedObject private var kit = FeedbackKit.shared
    @Environment(\.openURL) private var openURL

    public init() {}

    public var body: some View {
        if let url = kit.config.writeReviewURL {
            Button {
                kit.didOpenStorePage()
                openURL(url)
            } label: {
                Label(kit.text("row.rateApp", kit.config.appName), systemImage: "star")
            }
        }
    }
}

/// A ready-made "Help and feedback" section with both rows and the privacy footer.
///
/// ```swift
/// List {
///     FeedbackSettingsSection()
/// }
/// ```
public struct FeedbackSettingsSection<Extra: View>: View {
    @ObservedObject private var kit = FeedbackKit.shared
    private let extraRows: Extra

    /// - Parameter extraRows: your own rows to add, such as "Report a wrong text".
    public init(@ViewBuilder extraRows: () -> Extra) {
        self.extraRows = extraRows()
    }

    public var body: some View {
        Section {
            SendFeedbackRow()
            RateAppRow()
            extraRows
        } header: {
            Text(kit.text("section.title"))
        } footer: {
            Text(kit.text("row.footer"))
        }
    }
}

extension FeedbackSettingsSection where Extra == EmptyView {
    public init() { self.init { EmptyView() } }
}

/// A "Report this" link for error messages. Opens ``FeedbackSheet`` with the
/// topic "Something's not working", which pauses rating asks for the quiet period.
///
/// Log `FeedbackKit.log(.error)` when you show the error itself.
public struct ReportThisButton: View {
    @ObservedObject private var kit = FeedbackKit.shared
    @State private var showSheet = false

    public init() {}

    public var body: some View {
        Button(kit.text("report.button")) { showSheet = true }
            .sheet(isPresented: $showSheet) { FeedbackSheet(topic: .problem) }
    }
}
