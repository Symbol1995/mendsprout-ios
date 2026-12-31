import XCTest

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
    private func capture(_ name:String,_ app:XCUIApplication) {
        let shot = XCTAttachment(screenshot:app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
