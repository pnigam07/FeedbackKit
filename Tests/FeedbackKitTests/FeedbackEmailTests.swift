import XCTest
@testable import FeedbackKit

final class FeedbackEmailTests: XCTestCase {

    private let config = FeedbackConfig(
        appName: "Test App",
        supportEmail: "help@example.com",
        appStoreID: "1234567890",
        extraDeviceDetails: { ["Sangam: on"] }
    )

    func testSubjectNamesAppTopicAndPlatform() {
        let email = FeedbackEmail(config: config, topic: .problem, detailLines: [], detailsHeading: "Details")
        XCTAssertTrue(email.subject.hasPrefix("Test App feedback: Something's not working ("))
        XCTAssertTrue(email.subject.contains(DeviceDetails.platformName))
        XCTAssertEqual(email.recipient, "help@example.com")
    }

    func testSubjectWithoutTopic() {
        let email = FeedbackEmail(config: config, topic: nil, detailLines: [], detailsHeading: "Details")
        XCTAssertTrue(email.subject.hasPrefix("Test App feedback ("))
    }

    func testBodyHasNoDetailsWhenSwitchedOff() {
        let email = FeedbackEmail(config: config, topic: .idea, detailLines: [], detailsHeading: "Details")
        XCTAssertEqual(email.body.trimmingCharacters(in: .whitespacesAndNewlines), "")
    }

    func testBodyHoldsExactlyTheShownLines() {
        let lines = FeedbackEmail.detailLines(config: config)
        let email = FeedbackEmail(config: config, topic: .idea, detailLines: lines, detailsHeading: "Details")
        for line in lines { XCTAssertTrue(email.body.contains(line)) }
        XCTAssertTrue(email.body.contains("— Details —"))
        // Only the heading, the shown lines and blank space to write in.
        let nonEmpty = email.body.split(separator: "\n").map(String.init)
        XCTAssertEqual(nonEmpty, ["— Details —"] + lines)
    }

    func testDetailLinesIncludeExtrasAndStandardFacts() {
        let lines = FeedbackEmail.detailLines(config: config)
        XCTAssertEqual(lines.count, 5)
        XCTAssertTrue(lines[0].hasPrefix("App: Test App"))
        XCTAssertTrue(lines[1].hasPrefix(DeviceDetails.platformName + ": "))
        XCTAssertTrue(lines[2].hasPrefix("Device: "))
        XCTAssertTrue(lines[3].hasPrefix("Language: "))
        XCTAssertEqual(lines[4], "Sangam: on")
    }

    func testLanguageOverrideIsReported() {
        var hindi = config
        hindi.languageCode = "hi"
        XCTAssertTrue(FeedbackEmail.detailLines(config: hindi).contains("Language: hi"))
    }

    func testMailtoURLEncodesSubjectAndBody() throws {
        let email = FeedbackEmail(config: config, topic: .question, detailLines: ["A+B: 1 & 2"], detailsHeading: "Details")
        let url = try XCTUnwrap(email.mailtoURL)
        XCTAssertEqual(url.scheme, "mailto")
        XCTAssertTrue(url.absoluteString.hasPrefix("mailto:help@example.com?"))
        XCTAssertFalse(url.absoluteString.contains("+"), "a + would turn into a space in some mail apps")
        let components = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
        XCTAssertEqual(components.queryItems?.first { $0.name == "subject" }?.value, email.subject)
        XCTAssertEqual(components.queryItems?.first { $0.name == "body" }?.value, email.body)
    }

    func testWriteReviewURL() {
        XCTAssertEqual(config.writeReviewURL?.absoluteString,
                       "https://apps.apple.com/app/id1234567890?action=write-review")
        var noID = config
        noID.appStoreID = nil
        XCTAssertNil(noID.writeReviewURL)
        noID.appStoreID = ""
        XCTAssertNil(noID.writeReviewURL)
    }
}

final class LocalizationTests: XCTestCase {

    private func keys(for language: String) throws -> Set<String> {
        let path = try XCTUnwrap(Bundle.module.path(forResource: language, ofType: "lproj"))
        let file = try XCTUnwrap(Bundle(path: path)?.path(forResource: "Localizable", ofType: "strings"))
        let dict = try XCTUnwrap(NSDictionary(contentsOfFile: file) as? [String: String])
        return Set(dict.keys)
    }

    func testEveryLanguageHasEveryEnglishKey() throws {
        let english = try keys(for: "en")
        XCTAssertFalse(english.isEmpty)
        for language in L10n.supportedLanguages where language != "en" {
            let other = try keys(for: language)
            XCTAssertEqual(english.subtracting(other), [], "missing \(language) strings")
            XCTAssertEqual(other.subtracting(english), [], "\(language) strings with no English key")
        }
    }

    func testEveryShippedLanguageIsListed() throws {
        let resources = try XCTUnwrap(Bundle.module.resourcePath)
        let folders = try FileManager.default.contentsOfDirectory(atPath: resources)
            .filter { $0.hasSuffix(".lproj") && $0 != "Base.lproj" }
            .map { String($0.dropLast(".lproj".count)) }
        XCTAssertEqual(Set(folders), Set(L10n.supportedLanguages),
                       "add new languages to L10n.supportedLanguages so the tests check them")
    }

    func testLanguageOverrideReturnsHindi() {
        XCTAssertEqual(L10n.string("row.sendFeedback", language: "en"), "Send feedback")
        XCTAssertEqual(L10n.string("row.sendFeedback", language: "hi"), "सुझाव भेजें")
        XCTAssertEqual(L10n.string("row.sendFeedback", language: "es"), "Enviar comentarios")
        XCTAssertEqual(L10n.format("card.title", language: "en", "Trivani"), "How's Trivani working for you?")
    }

    func testEveryTopicHasText() {
        for topic in FeedbackTopic.allCases {
            for language in L10n.supportedLanguages {
                XCTAssertNotEqual(L10n.string(topic.localizationKey, language: language), topic.localizationKey)
            }
        }
    }
}
