import XCTest
final class SapChorusUITests:XCTestCase{
    func testWriteAndRead(){
        let app=XCUIApplication();app.launch()
        if app.buttons["Continue"].waitForExistence(timeout:4){app.buttons["Continue"].tap();app.buttons["Open notebook"].tap()}
        let name="UI Poem "+UUID().uuidString.prefix(4)
        XCTAssertTrue(app.buttons["New poem"].waitForExistence(timeout:4))
        app.buttons["New poem"].tap()
        app.buttons["poemSave"].tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout:3));app.alerts.buttons["OK"].tap()
        let title=app.textFields["poemTitle"];title.tap();title.typeText(String(name))
        app.buttons["editorDone"].tap()
        let field=app.descendants(matching:.any)["lineText"].firstMatch
        if !field.isHittable{app.swipeUp()}
        field.tap();field.typeText("A quiet winter door")
        app.buttons["poemSave"].tap()
        XCTAssertTrue(app.buttons[String(name)].waitForExistence(timeout:5))
        app.buttons[String(name)].tap()
        let atlas=app.buttons["Line atlas"];if !atlas.isHittable{app.swipeUp()};atlas.tap()
        XCTAssertTrue(app.staticTexts["A map of the verse."].waitForExistence(timeout:4))
        let screen=XCTAttachment(screenshot:XCUIScreen.main.screenshot());screen.name="LineAtlas";screen.lifetime = .keepAlways;add(screen)
        app.navigationBars.buttons.element(boundBy:0).tap()
        let rehearse=app.buttons["Rehearse reading"];if !rehearse.isHittable{app.swipeUp()};rehearse.tap()
        app.buttons["Start reading"].tap();sleep(1);app.buttons["Pause"].tap();app.buttons["Resume"].tap();sleep(1)
        app.buttons["rehearsalSave"].tap()
        app.navigationBars.buttons.element(boundBy:0).tap()
        app.terminate();app.launch()
        XCTAssertTrue(app.buttons[String(name)].waitForExistence(timeout:5))
        let archive=app.buttons.containing(.staticText,identifier:"Rehearsal archive").firstMatch
        for _ in 0..<4{if archive.isHittable{break};app.swipeUp()}
        archive.tap()
        XCTAssertTrue(app.buttons["Take: "+name].waitForExistence(timeout:5))
    }
}
