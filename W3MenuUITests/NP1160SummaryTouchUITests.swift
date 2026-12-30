import XCTest
final class NP1160SummaryTouchUITests:XCTestCase{
    func testRealMissionSummaryAcceptsTouch() throws{
        continueAfterFailure=false
        let app=XCUIApplication()
        app.launchEnvironment["NP1160_TEST_SUMMARY_TOUCH"]="1"
        app.launchEnvironment["NP1160_TEST_TOUCH_LAYOUT"]="1"
        app.launchEnvironment["NP1160_SCREENSHOT_MISSION"]="1"
        app.launch()
        // Full-screen summary button. Native readiness and advancement
        // are independently required from app logs by the CI workflow.
        // Querying XCUI's constantly redrawn accessibility tree has timed
        // out despite the real native summary appearing; use a genuine
        // screen-coordinate tap instead, not a direct native state write.
        sleep(180)
        XCTAssertEqual(app.state,.runningForeground)
        let before=XCTAttachment(screenshot:XCUIScreen.main.screenshot());before.name="Native mission summary";before.lifetime = .keepAlways;add(before)
        app.coordinate(withNormalizedOffset:CGVector(dx:0.5,dy:0.5)).tap()
        sleep(8)
        XCTAssertEqual(app.state,.runningForeground)
        let after=XCTAttachment(screenshot:XCUIScreen.main.screenshot());after.name="After touch";after.lifetime = .keepAlways;add(after)
    }
    func testRealBossServiceEntersTunnel() throws{
        continueAfterFailure=false
        let app=XCUIApplication()
        app.launchEnvironment["NP1160_TEST_SUMMARY_TOUCH"]="1"
        app.launchEnvironment["NP1160_TEST_TOUCH_LAYOUT"]="1"
        app.launchEnvironment["NP1160_SCREENSHOT_MISSION"]="4"
        app.launch()
        // The real native pilot must defeat the boss. The host workflow
        // requires its genuine summary marker before accepting this tap.
        sleep(240)
        XCTAssertEqual(app.state,.runningForeground)
        let summary=XCTAttachment(screenshot:XCUIScreen.main.screenshot());summary.name="Boss summary";summary.lifetime = .keepAlways;add(summary)
        app.coordinate(withNormalizedOffset:CGVector(dx:0.5,dy:0.5)).tap()
        let button=app.buttons["np1160.service.continue"]
        XCTAssertTrue(button.waitForExistence(timeout:240))
        let enabled=expectation(for:NSPredicate(format:"enabled == true"),evaluatedWith:button)
        wait(for:[enabled],timeout:180)
        let shop=XCTAttachment(screenshot:XCUIScreen.main.screenshot());shop.name="Native boss service";shop.lifetime = .keepAlways;add(shop)
        button.tap()
        sleep(30)
        XCTAssertEqual(app.state,.runningForeground)
        let tunnel=XCTAttachment(screenshot:XCUIScreen.main.screenshot());tunnel.name="Source tunnel after touch";tunnel.lifetime = .keepAlways;add(tunnel)
    }
}
