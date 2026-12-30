import XCTest
final class NP1160SummaryTouchUITests:XCTestCase{
    private func tapArmedSummary(_ app:XCUIApplication,name:String,timeout:TimeInterval){
        let button=app.buttons["np1160.summary.continue"]
        XCTAssertTrue(button.waitForExistence(timeout:timeout))
        let enabled=expectation(for:NSPredicate(format:"enabled == true"),evaluatedWith:button)
        wait(for:[enabled],timeout:180)
        XCTAssertEqual(app.state,.runningForeground)
        let before=XCTAttachment(screenshot:XCUIScreen.main.screenshot());before.name=name;before.lifetime = .keepAlways;add(before)
        button.tap()
    }
    func testRealMissionSummaryAcceptsTouch() throws{
        continueAfterFailure=false
        let app=XCUIApplication()
        app.launchEnvironment["NP1160_TEST_SUMMARY_TOUCH"]="1"
        app.launchEnvironment["NP1160_TEST_TOUCH_LAYOUT"]="1"
        app.launchEnvironment["NP1160_SCREENSHOT_MISSION"]="1"
        app.launch()
        // A genuine touch is accepted only when the original native
        // summary is armed. XCTest must find the real enabled button;
        // the CI log independently requires the native advance marker.
        tapArmedSummary(app,name:"Native mission summary",timeout:300)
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
        app.launchEnvironment["NP1160_TEST_CAMPAIGN_DEV_SERVICE"]="1"
        app.launch()
        // Cold Metal model setup can temporarily block accessibility snapshotting
        // (recorded build83 iPad). Let initialization proceed before querying UI.
        sleep(60)
        // Original boss trophy and roll-up must finish before the real tap.
        // CI independently requires native completion then service/tunnel.
        tapArmedSummary(app,name:"Boss summary",timeout:360)
        let button=app.buttons["np1160.service.continue"]
        XCTAssertTrue(button.waitForExistence(timeout:240))
        let enabled=expectation(for:NSPredicate(format:"enabled == true"),evaluatedWith:button)
        wait(for:[enabled],timeout:180)
        let item=app.buttons["np1160.service.item.9"]
        XCTAssertTrue(item.waitForExistence(timeout:30))
        item.tap()
        let shop=XCTAttachment(screenshot:XCUIScreen.main.screenshot());shop.name="Native boss service";shop.lifetime = .keepAlways;add(shop)
        // The user presses the visible Polish label, not a simulator shortcut.
        button.coordinate(withNormalizedOffset:CGVector(dx:0.23,dy:0.5)).tap()
        sleep(45)
        XCTAssertEqual(app.state,.runningForeground)
        let tunnel=XCTAttachment(screenshot:XCUIScreen.main.screenshot());tunnel.name="Source tunnel after touch";tunnel.lifetime = .keepAlways;add(tunnel)
    }

    // The iPad host log showed a 546s display stall beginning with the
    // first accessibility hierarchy request despite successful Metal setup.
    // Keep AX out of active combat, and don't make screenshot capture a
    // prerequisite for the two real taps. The workflow independently
    // requires actual native readiness, press, route and Metal completion.
    private func tapDeferredSummary(_ app:XCUIApplication,delay:UInt32){
        sleep(delay)
        let button=app.buttons["np1160.summary.continue"]
        XCTAssertTrue(button.waitForExistence(timeout:120))
        let enabled=expectation(for:NSPredicate(format:"enabled == true"),evaluatedWith:button)
        wait(for:[enabled],timeout:180)
        button.tap()
    }
    func testRealMissionSummaryAcceptsTouchiPadDeferred() throws{
        continueAfterFailure=false
        let app=XCUIApplication()
        app.launchEnvironment["NP1160_TEST_SUMMARY_TOUCH"]="1"
        app.launchEnvironment["NP1160_TEST_TOUCH_LAYOUT"]="1"
        app.launchEnvironment["NP1160_SCREENSHOT_MISSION"]="1"
        app.launch()
        tapDeferredSummary(app,delay:120)
        sleep(12)
        XCTAssertEqual(app.state,.runningForeground)
    }
    func testRealBossServiceEntersTunneliPadDeferred() throws{
        continueAfterFailure=false
        let app=XCUIApplication()
        app.launchEnvironment["NP1160_TEST_SUMMARY_TOUCH"]="1"
        app.launchEnvironment["NP1160_TEST_TOUCH_LAYOUT"]="1"
        app.launchEnvironment["NP1160_SCREENSHOT_MISSION"]="4"
        app.launchEnvironment["NP1160_TEST_CAMPAIGN_DEV_SERVICE"]="1"
        app.launch()
        tapDeferredSummary(app,delay:240)
        sleep(45)
        let button=app.buttons["np1160.service.continue"]
        XCTAssertTrue(button.waitForExistence(timeout:240))
        let enabled=expectation(for:NSPredicate(format:"enabled == true"),evaluatedWith:button)
        wait(for:[enabled],timeout:180)
        let item=app.buttons["np1160.service.item.9"]
        XCTAssertTrue(item.waitForExistence(timeout:30))
        item.tap()
        button.coordinate(withNormalizedOffset:CGVector(dx:0.23,dy:0.5)).tap()
        sleep(45)
        XCTAssertEqual(app.state,.runningForeground)
    }
}
