import XCTest
@testable import FeedbackKit

/// One test (or more) for every rule in FeedbackRules and FeedbackEngine.
final class FeedbackRulesTests: XCTestCase {

    private let day: TimeInterval = 86_400
    private var clock = Date(timeIntervalSince1970: 1_800_000_000)
    private var version = "1.0"
    private var store: InMemoryFeedbackStore!
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func makeConfig(_ change: (inout FeedbackConfig) -> Void = { _ in }) -> FeedbackConfig {
        var config = FeedbackConfig(appName: "Test", supportEmail: "help@example.com", appStoreID: "123")
        change(&config)
        return config
    }

    private func makeEngine(_ config: FeedbackConfig? = nil) -> FeedbackEngine {
        FeedbackEngine(
            config: config ?? makeConfig(),
            store: store,
            now: { [unowned self] in clock },
            calendar: calendar,
            appVersion: { [unowned self] in version }
        )
    }

    private func advance(days: Double) { clock = clock.addingTimeInterval(days * day) }

    /// Opens the app, then logs a happy moment on `days` different days, one per day.
    private func makeEligibleEngine(_ config: FeedbackConfig? = nil) -> FeedbackEngine {
        let engine = makeEngine(config)
        engine.log(.appOpened)
        for _ in 0..<5 {
            engine.log(.happyMoment)
            advance(days: 1)
        }
        advance(days: 2) // 7 days since first open
        engine.log(.appOpened)
        return engine
    }

    override func setUp() {
        super.setUp()
        store = InMemoryFeedbackStore()
    }

    // MARK: Eligible path

    func testEligibleAfterSevenDaysAndFiveHappyDays() {
        let engine = makeEligibleEngine()
        XCTAssertEqual(engine.reviewDecision(), .allowed)
        XCTAssertEqual(engine.cardDecision(), .allowed)
    }

    // MARK: Rule 1: kill switch

    func testKillSwitchBlocksPromptAndCard() {
        let engine = makeEligibleEngine(makeConfig { $0.isRatingPromptEnabled = false })
        XCTAssertEqual(engine.reviewDecision(), .blocked(.disabled))
        XCTAssertEqual(engine.cardDecision(), .blocked(.disabled))
    }

    func testKillSwitchHidesAnActiveCard() {
        let engine = makeEligibleEngine()
        engine.recordCardShown()
        engine.config.isRatingPromptEnabled = false
        XCTAssertEqual(engine.cardDecision(), .blocked(.disabled))
    }

    func testKillSwitchBeatsForceEligible() {
        let engine = makeEngine(makeConfig { $0.isRatingPromptEnabled = false; $0.debugForceEligible = true })
        XCTAssertEqual(engine.reviewDecision(), .blocked(.disabled))
    }

    // MARK: Rule 2: days since first open

    func testNeverOpenedIsTooNew() {
        let engine = makeEngine()
        XCTAssertEqual(engine.reviewDecision(), .blocked(.tooNew))
    }

    func testSixDaysIsTooNewSevenIsEnough() {
        let engine = makeEngine()
        engine.log(.appOpened)
        for _ in 0..<5 { engine.log(.happyMoment); advance(days: 1) }
        advance(days: 0.99) // 5.99 days
        XCTAssertEqual(engine.reviewDecision(), .blocked(.tooNew))
        advance(days: 1.01) // 7 days
        XCTAssertEqual(engine.reviewDecision(), .allowed)
    }

    func testFirstOpenDateIsKeptOnLaterOpens() {
        let engine = makeEngine()
        engine.log(.appOpened)
        let first = engine.state.firstOpenDate
        advance(days: 3)
        engine.log(.appOpened)
        XCTAssertEqual(engine.state.firstOpenDate, first)
    }

    // MARK: Rule 3: happy days

    func testFourHappyDaysIsNotEnough() {
        let engine = makeEngine()
        engine.log(.appOpened)
        for _ in 0..<4 { engine.log(.happyMoment); advance(days: 1) }
        advance(days: 10)
        XCTAssertEqual(engine.reviewDecision(), .blocked(.notEnoughHappyDays))
        XCTAssertEqual(engine.cardDecision(), .blocked(.notEnoughHappyDays))
    }

    func testManyHappyMomentsOnOneDayCountOnce() {
        let engine = makeEngine()
        engine.log(.appOpened)
        for _ in 0..<10 { engine.log(.happyMoment); advance(days: 0.01) }
        XCTAssertEqual(engine.state.happyDayCount, 1)
    }

    func testHappyMomentsAcrossMidnightCountAsTwoDays() {
        clock = calendar.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 23, minute: 59))!
        let engine = makeEngine()
        engine.log(.happyMoment)
        advance(days: 2.0 / 1440) // two minutes later, next day
        engine.log(.happyMoment)
        XCTAssertEqual(engine.state.happyDayCount, 2)
    }

    // MARK: Rule 4: once per version, 120 days apart

    func testOnlyOneAskPerVersion() {
        let engine = makeEligibleEngine()
        engine.recordReviewRequested()
        XCTAssertEqual(engine.reviewDecision(), .blocked(.alreadyAskedThisVersion))
        advance(days: 400)
        XCTAssertEqual(engine.reviewDecision(), .blocked(.alreadyAskedThisVersion))
    }

    func testNewVersionWaits120Days() {
        let engine = makeEligibleEngine()
        engine.recordReviewRequested()
        version = "1.1"
        advance(days: 119)
        XCTAssertEqual(engine.reviewDecision(), .blocked(.askedRecently))
        advance(days: 1)
        XCTAssertEqual(engine.reviewDecision(), .allowed)
    }

    func testOpeningStorePageSkipsThisVersion() {
        let engine = makeEligibleEngine()
        engine.recordStorePageOpened()
        XCTAssertEqual(engine.reviewDecision(), .blocked(.alreadyAskedThisVersion))
        version = "1.1"
        XCTAssertEqual(engine.reviewDecision(), .allowed)
    }

    // MARK: Rule 5: quiet after feedback or a report

    func testFeedbackPausesFor14Days() {
        let engine = makeEligibleEngine()
        engine.log(.feedbackStarted)
        XCTAssertEqual(engine.reviewDecision(), .blocked(.recentFeedback))
        XCTAssertEqual(engine.cardDecision(), .blocked(.recentFeedback))
        advance(days: 13.9)
        XCTAssertEqual(engine.reviewDecision(), .blocked(.recentFeedback))
        advance(days: 0.1)
        XCTAssertEqual(engine.reviewDecision(), .allowed)
    }

    // MARK: Rule 6: no ask after an error in this session

    func testErrorBlocksUntilNextSession() {
        let engine = makeEligibleEngine()
        engine.log(.error)
        XCTAssertEqual(engine.reviewDecision(), .blocked(.errorThisSession))
        XCTAssertEqual(engine.cardDecision(), .blocked(.errorThisSession))
        advance(days: 1)
        XCTAssertEqual(engine.reviewDecision(), .blocked(.errorThisSession))
        engine.log(.appOpened)
        XCTAssertEqual(engine.reviewDecision(), .allowed)
    }

    func testErrorIsNotPersisted() {
        let engine = makeEligibleEngine()
        engine.log(.error)
        let relaunched = makeEngine()
        XCTAssertFalse(relaunched.errorThisSession)
        XCTAssertEqual(relaunched.reviewDecision(), .allowed)
    }

    // MARK: Pause (never-ask screens)

    func testPauseBlocksPromptAndCard() {
        let engine = makeEligibleEngine()
        engine.isPaused = true
        XCTAssertEqual(engine.reviewDecision(), .blocked(.paused))
        XCTAssertEqual(engine.cardDecision(), .blocked(.paused))
        engine.isPaused = false
        XCTAssertEqual(engine.reviewDecision(), .allowed)
    }

    func testPauseHidesAnActiveCard() {
        let engine = makeEligibleEngine()
        engine.recordCardShown()
        engine.isPaused = true
        XCTAssertEqual(engine.cardDecision(), .blocked(.paused))
    }

    // MARK: Card: monthly, closable, stops for good

    func testActiveCardStaysUntilClosed() {
        let engine = makeEligibleEngine()
        engine.recordCardShown()
        advance(days: 3)
        XCTAssertEqual(engine.cardDecision(), .allowed)
    }

    func testClosedCardReturnsAfter30Days() {
        let engine = makeEligibleEngine()
        engine.recordCardShown()
        engine.recordCardDismissed()
        advance(days: 29)
        XCTAssertEqual(engine.cardDecision(), .blocked(.cardShownRecently))
        advance(days: 1)
        XCTAssertEqual(engine.cardDecision(), .allowed)
    }

    func testCardRetiresAfterThreeCloses() {
        let engine = makeEligibleEngine()
        for _ in 0..<3 {
            engine.recordCardShown()
            engine.recordCardDismissed()
            advance(days: 31)
        }
        XCTAssertTrue(engine.state.isCardRetired)
        XCTAssertEqual(engine.cardDecision(), .blocked(.cardRetired))
    }

    func testTwoClosesDoNotRetire() {
        let engine = makeEligibleEngine()
        for _ in 0..<2 {
            engine.recordCardShown()
            engine.recordCardDismissed()
            advance(days: 31)
        }
        XCTAssertEqual(engine.cardDecision(), .allowed)
    }

    func testCardRetiresAfterButtonTap() {
        let engine = makeEligibleEngine()
        engine.recordCardShown()
        engine.recordCardActionTaken()
        advance(days: 365)
        XCTAssertEqual(engine.cardDecision(), .blocked(.cardRetired))
    }

    func testRecordCardShownTwiceKeepsFirstDate() {
        let engine = makeEligibleEngine()
        engine.recordCardShown()
        let shown = engine.state.lastCardShownDate
        advance(days: 2)
        engine.recordCardShown()
        XCTAssertEqual(engine.state.lastCardShownDate, shown)
    }

    // MARK: Card and prompt never in the same week

    func testNoCardWithinAWeekOfAPrompt() {
        let engine = makeEligibleEngine()
        engine.recordReviewRequested()
        advance(days: 6)
        XCTAssertEqual(engine.cardDecision(), .blocked(.tooCloseToOtherAsk))
        advance(days: 1)
        XCTAssertEqual(engine.cardDecision(), .allowed)
    }

    func testNoPromptWhileCardIsShowingOrWithinAWeek() {
        let engine = makeEligibleEngine()
        engine.recordCardShown()
        XCTAssertEqual(engine.reviewDecision(), .blocked(.tooCloseToOtherAsk))
        engine.recordCardDismissed()
        advance(days: 6)
        XCTAssertEqual(engine.reviewDecision(), .blocked(.tooCloseToOtherAsk))
        advance(days: 1)
        XCTAssertEqual(engine.reviewDecision(), .allowed)
    }

    // MARK: Debug controls

    func testForceEligibleSkipsTimingRules() {
        let engine = makeEngine(makeConfig { $0.debugForceEligible = true })
        XCTAssertEqual(engine.reviewDecision(), .allowed)
        engine.recordReviewRequested()
        XCTAssertEqual(engine.reviewDecision(), .allowed)
        XCTAssertEqual(engine.cardDecision(), .allowed)
    }

    func testResetClearsEverything() {
        let engine = makeEligibleEngine()
        engine.recordReviewRequested()
        engine.log(.error)
        engine.reset()
        XCTAssertEqual(engine.state, FeedbackState())
        XCTAssertFalse(engine.errorThisSession)
        XCTAssertEqual(store.state, FeedbackState())
    }

    // MARK: Storage

    func testStateSurvivesRelaunchThroughUserDefaults() {
        let defaults = UserDefaults(suiteName: "FeedbackKitTests.\(UUID().uuidString)")!
        let config = makeConfig()
        let first = FeedbackEngine(config: config, store: UserDefaultsFeedbackStore(defaults: defaults),
                                   now: { [unowned self] in clock }, calendar: calendar, appVersion: { "1.0" })
        first.log(.appOpened)
        first.log(.happyMoment)
        first.recordReviewRequested()

        let second = FeedbackEngine(config: config, store: UserDefaultsFeedbackStore(defaults: defaults))
        XCTAssertEqual(second.state, first.state)
        XCTAssertEqual(second.state.happyDayCount, 1)
        XCTAssertEqual(second.state.lastReviewRequestVersion, "1.0")
    }

    func testCustomThresholds() {
        let config = makeConfig {
            $0.thresholds = .init(minDaysSinceFirstOpen: 0, minHappyDays: 1)
        }
        let engine = makeEngine(config)
        engine.log(.appOpened)
        XCTAssertEqual(engine.reviewDecision(), .blocked(.notEnoughHappyDays))
        engine.log(.happyMoment)
        XCTAssertEqual(engine.reviewDecision(), .allowed)
    }
}
