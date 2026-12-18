import Foundation

/// What a feedback email is about. Picked with one tap in the feedback sheet.
public enum FeedbackTopic: String, CaseIterable, Identifiable, Sendable {
    case idea
    case problem
    case question
    case other

    public var id: String { rawValue }

    /// English name used in the email subject, so the inbox sorts the same in every language.
    public var subjectName: String {
        switch self {
        case .idea: "Idea"
        case .problem: "Something's not working"
        case .question: "Question"
        case .other: "Other"
        }
    }

    var localizationKey: String { "topic.\(rawValue)" }
}

/// App and device facts for the feedback email. Only these facts: never user content,
/// account details, counts of the user's data or log files.
public enum DeviceDetails {
    public static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
    }

    public static var buildNumber: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
    }

    public static var platformName: String {
        #if os(iOS)
        return "iOS"
        #elseif os(macOS)
        return "macOS"
        #else
        return "Apple"
        #endif
    }

    public static var osVersion: String {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        return v.patchVersion == 0
            ? "\(v.majorVersion).\(v.minorVersion)"
            : "\(v.majorVersion).\(v.minorVersion).\(v.patchVersion)"
    }

    /// The model identifier, such as `iPhone17,1`.
    public static var deviceModel: String {
        if let simulated = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] {
            return "\(simulated) (Simulator)"
        }
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) { raw in
            String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self)
        }
    }

    public static func appLanguage(override: String?) -> String {
        override ?? Bundle.main.preferredLocalizations.first ?? Locale.current.identifier
    }
}

/// Builds the subject, body and `mailto:` link for a feedback email.
public struct FeedbackEmail: Equatable, Sendable {
    public var recipient: String
    public var subject: String
    public var body: String

    /// - Parameters:
    ///   - config: supplies the recipient and the app name for the subject.
    ///   - topic: the topic the user picked, if any.
    ///   - detailLines: the lines from ``detailLines(config:)``; pass `[]` when the
    ///     user turned "Include app and device details" off.
    ///   - detailsHeading: the heading above the details, in the user's language.
    public init(config: FeedbackConfig, topic: FeedbackTopic?, detailLines: [String], detailsHeading: String) {
        recipient = config.supportEmail
        let topicPart = topic.map { ": \($0.subjectName)" } ?? ""
        subject = "\(config.appName) feedback\(topicPart) (\(DeviceDetails.platformName) \(DeviceDetails.appVersion), build \(DeviceDetails.buildNumber))"
        if detailLines.isEmpty {
            body = "\n\n"
        } else {
            body = "\n\n\n— \(detailsHeading) —\n" + detailLines.joined(separator: "\n")
        }
    }

    /// The lines shown to the user under the switch and added to the email body.
    public static func detailLines(config: FeedbackConfig) -> [String] {
        [
            "App: \(config.appName) \(DeviceDetails.appVersion) (\(DeviceDetails.buildNumber))",
            "\(DeviceDetails.platformName): \(DeviceDetails.osVersion)",
            "Device: \(DeviceDetails.deviceModel)",
            "Language: \(DeviceDetails.appLanguage(override: config.languageCode))"
        ] + config.extraDeviceDetails()
    }

    /// A `mailto:` link for when the in-app mail sheet isn't available.
    public var mailtoURL: URL? {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = recipient
        components.queryItems = [
            URLQueryItem(name: "subject", value: subject),
            URLQueryItem(name: "body", value: body)
        ]
        // URLComponents leaves "+" alone, which some mail apps read as a space.
        components.percentEncodedQuery = components.percentEncodedQuery?
            .replacingOccurrences(of: "+", with: "%2B")
        return components.url
    }
}
