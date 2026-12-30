import XCTest
import Darwin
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

    // Do not request AX hierarchy or screenshots during live iPad combat.
    // These test-only notifications announce the actual source button state
    // and screen-space centers; they never invoke an action themselves.
    #if targetEnvironment(simulator)
    private final class CoordinateSignal {
        let name:String,token:Int32
        init(_ event:String)throws{
            name="com.synixad.nebulance.test.coordinate."+event
            var t:Int32=0
            guard NP1160TestNotify.register(name,&t)==0 else{throw NSError(domain:name,code:1,userInfo:nil)}
            token=t
            guard NP1160TestNotify.set(token,0)==0 else{NP1160TestNotify.cancel(token);throw NSError(domain:name,code:2,userInfo:nil)}
        }
        deinit{NP1160TestNotify.cancel(token)}
        func wait(_ timeout:TimeInterval)throws->UInt64{
            let deadline=Date().addingTimeInterval(timeout)
            repeat{
                var state:UInt64=0
                guard NP1160TestNotify.get(token,&state)==0 else{throw NSError(domain:name,code:3,userInfo:nil)}
                if state>0{return state}
                Thread.sleep(forTimeInterval:0.25)
            }while Date()<deadline
            throw NSError(domain:name,code:4,userInfo:[NSLocalizedDescriptionKey:"Actual visible source control did not become ready"])
        }
        func tap(_ app:XCUIApplication)throws{
            let state=try wait(240)
            let x=Double(state>>32)/1_000_000,y=Double(state&0xFFFFFFFF)/1_000_000
            XCTAssertTrue(x>0 && x<1 && y>0 && y<1)
            app.coordinate(withNormalizedOffset:CGVector(dx:x,dy:y)).tap()
        }
    }
    private func coordinateApp(mission:String,boss:Bool)->XCUIApplication{
        let app=XCUIApplication()
        app.launchEnvironment["NP1160_TEST_SUMMARY_TOUCH"]="1"
        app.launchEnvironment["NP1160_TEST_TOUCH_LAYOUT"]="1"
        app.launchEnvironment["NP1160_TEST_COORD_TOUCH"]="1"
        app.launchEnvironment["NP1160_SCREENSHOT_MISSION"]=mission
        if boss{app.launchEnvironment["NP1160_TEST_CAMPAIGN_DEV_SERVICE"]="1"}
        return app
    }
    func testRealBossServiceCoordinateTouch()throws{
        continueAfterFailure=false
        let armed=try CoordinateSignal("summaryArmed")
        let item=try CoordinateSignal("serviceItem9"),selected=try CoordinateSignal("serviceItem9Selected")
        let tunnel=try CoordinateSignal("serviceContinue")
        let app=coordinateApp(mission:"4",boss:true)
        app.launch()
        _=try armed.wait(900)
        app.coordinate(withNormalizedOffset:CGVector(dx:0.5,dy:0.5)).tap()
        try item.tap(app)
        _=try selected.wait(60)
        try tunnel.tap(app)
        // The workflow independently requires native route and Metal success.
        sleep(60)
    }
    func testRealMissionSummaryCoordinateTouch()throws{
        continueAfterFailure=false
        let armed=try CoordinateSignal("summaryArmed")
        let app=coordinateApp(mission:"1",boss:false)
        app.launch()
        _=try armed.wait(900)
        app.coordinate(withNormalizedOffset:CGVector(dx:0.5,dy:0.5)).tap()
        sleep(20)
    }
    #endif
}
