import XCTest
import StoreKitTest

final class StudioFlowTests:XCTestCase {
    func testCreateProjectAndOpenGuide() {
        let app = XCUIApplication()
        app.launchArguments += ["-adultContext","NO","-allowAdvertising","NO"]
        app.launch()
        XCTAssertTrue(app.buttons["Start a repair"].waitForExistence(timeout:10))
        capture("01-studio", app)
        app.buttons["Start a repair"].tap()
        if !app.buttons["Create repair plan"].isHittable { app.swipeUp() }
        XCTAssertTrue(app.buttons["Create repair plan"].waitForExistence(timeout:5))
        capture("02-intake", app)
        app.buttons["Create repair plan"].tap()
        let project = app.buttons.matching(NSPredicate(format:"label CONTAINS %@", "Jeans")).firstMatch
        XCTAssertTrue(project.waitForExistence(timeout:10))
        capture("03-projects", app)
        project.tap()
        XCTAssertTrue(app.staticTexts["Patch a small woven fabric hole"].waitForExistence(timeout:5))
        capture("04-guide",app)
        // Capture the actual lower checklist, not a reconstruction of the guide.
        app.swipeUp()
        if !app.staticTexts["Step by step"].isHittable { app.swipeUp() }
        capture("05-checklist",app)
    }
    func testRemoveAdsReviewScreenshot() throws {
        let url = try XCTUnwrap(Bundle(for:type(of:self)).url(forResource:"MendSprout",withExtension:"storekit"))
        let session = try SKTestSession(contentsOf:url)
        session.disableDialogs = true
        session.clearTransactions()
        defer { session.clearTransactions() }
        let app = XCUIApplication()
        app.launchArguments += ["-adultContext","NO","-allowAdvertising","NO"]
        app.launch()
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.staticTexts["Remove Ads"].firstMatch.waitForExistence(timeout:10))
        let purchase = app.buttons["removeAdsPurchase"]
        if !purchase.waitForExistence(timeout:10) {
            let check = app.buttons["Check availability"]
            if check.exists { check.tap() }
        }
        XCTAssertTrue(purchase.waitForExistence(timeout:20),"Local StoreKit product price is required for review screenshot")
        XCTAssertTrue(app.buttons["Restore purchases"].exists)
        XCTAssertTrue(purchase.isHittable)
        capture("06-remove-ads-review",app)
    }
    private func capture(_ name:String,_ app:XCUIApplication) {
        let shot = XCTAttachment(screenshot:app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
