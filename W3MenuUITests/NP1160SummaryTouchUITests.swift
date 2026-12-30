import XCTest
final class NP1160SummaryTouchUITests:XCTestCase{
    func testRealMissionSummaryAcceptsTouch() throws{
        continueAfterFailure=false
        let app=XCUIApplication()
        app.launchEnvironment["NP1160_TEST_SUMMARY_TOUCH"]="1"
        app.launchEnvironment["NP1160_TEST_TOUCH_LAYOUT"]="1"
        app.launchEnvironment["NP1160_SCREENSHOT_MISSION"]="1"
        app.launch()
        // Slow shared runners can take >150 s to compile the first Metal
        // frame. Do not query accessibility while the main loop is warming up.
        // The native summary remains awaiting actual touch once reached.
        sleep(120)
        let button=app.buttons["np1160.summary.continue"]
        XCTAssertTrue(button.waitForExistence(timeout:420),"Native mission must reach a real summary")
        // The original PC summary animates before accepting Fire.
        // Wait for that native timing rather than forcing a transition.
        sleep(7)
        XCTAssertTrue(button.isHittable)
        let before=XCTAttachment(screenshot:app.screenshot());before.name="Native mission summary";before.lifetime = .keepAlways;add(before)
        button.tap()
        let gone=NSPredicate(format:"exists == false")
        let done=expectation(for:gone,evaluatedWith:button)
        wait(for:[done],timeout:20)
        XCTAssertTrue(app.exists)
        let after=XCTAttachment(screenshot:app.screenshot());after.name="After touch";after.lifetime = .keepAlways;add(after)
    }
}
