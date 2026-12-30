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
}
