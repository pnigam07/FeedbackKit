import Foundation

/// Looks up FeedbackKit's own strings, honouring ``FeedbackConfig/languageCode``.
enum L10n {
    static func string(_ key: String, language: String?) -> String {
        bundle(for: language).localizedString(forKey: key, value: nil, table: "Localizable")
    }

    static func format(_ key: String, language: String?, _ args: CVarArg...) -> String {
        String(format: string(key, language: language), arguments: args)
    }

    private static func bundle(for language: String?) -> Bundle {
        guard let language,
              let path = Bundle.module.path(forResource: language, ofType: "lproj"),
              let bundle = Bundle(path: path)
        else { return .module }
        return bundle
    }

    /// The languages FeedbackKit ships text for.
    static let supportedLanguages = ["en", "hi", "es"]
}
