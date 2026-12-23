//
//  FullNotebookUITests.swift
//  InkUITests
//
//  Leaving a word, the free part and the offer, a purchase, Blitz and Duel.
//

import StoreKitTest
import XCTest

final class FullNotebookUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(fresh: Bool = true, access: String, language: String = "EN") {
        app.launchArguments = [
            "-skipSplash", "YES", "-onboardedV2", "YES", "-uiLanguage", language, "-access", access,
            "-freshProgress", fresh ? "YES" : "NO", "-blitzSeconds", "40",
        ]
        app.launch()
    }

    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func tap(_ id: String, until expected: String, file: StaticString = #filePath, line: UInt = #line) {
        let target = element(id)
        // The Desk's lower tiles are built only once they are scrolled near.
        for _ in 1...3 where !target.waitForExistence(timeout: 5) { app.swipeUp() }
        XCTAssertTrue(target.waitForExistence(timeout: 4), "\(id) not found", file: file, line: line)
        for _ in 1...3 where target.exists && !target.isHittable { app.swipeUp() }
        for _ in 1...2 {
            if target.exists && target.isHittable { target.tap() }
            if shows(expected) { return }
        }
        XCTFail("Tapping \(id) did not show \(expected)", file: file, line: line)
    }

    /// The Desk stays in the tree under a game, so its buttons must also be reachable.
    private func shows(_ id: String) -> Bool {
        guard id.hasPrefix("desk.") else { return element(id).waitForExistence(timeout: 6) }
        let reachable = expectation(for: NSPredicate(format: "exists == true AND hittable == true"), evaluatedWith: element("tab.desk"))
        return XCTWaiter.wait(for: [reachable], timeout: 6) == .completed
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Guesses rare letters until two of them are wrong, and returns the lives line.
    private func makeTwoMistakes() -> String {
        let lives = element("game.lives")
        var changes = 0
        for letter in ["Q", "X", "Z", "J", "V", "K"] where changes < 2 {
            let before = lives.label
            element("key.\(letter)").tap()
            if lives.label != before { changes += 1 }
        }
        XCTAssertEqual(changes, 2)
        return lives.label
    }

    func testLeavingAWordKeepsItsMistakes() {
        launch(access: "early")
        for (open, screen) in [("desk.play", "semester"), ("desk.daily", "daily")] {
            let start = screen == "daily" ? "daily.start" : open
            if screen == "daily" { tap(open, until: start) }
            tap(start, until: "game.stage")
            let slots = element("game.word").label
            let lives = makeTwoMistakes()
            tap("game.close", until: start)
            tap(start, until: "game.stage")
            XCTAssertEqual(element("game.lives").label, lives, "\(screen): leaving gave the lives back")
            shot("resumed \(screen)")

            // The app is closed outright, not just the screen.
            app.terminate()
            launch(fresh: false, access: "early")
            if screen == "daily" { tap(open, until: start) }
            tap(start, until: "game.stage")
            XCTAssertEqual(element("game.lives").label, lives, "\(screen): closing the app gave the lives back")
            XCTAssertEqual(element("game.word").label.count, slots.count, "\(screen): the word changed")
            tap("game.close", until: start)
        }
    }

    func testFreePartShowsTheOfferOnlyOutsideIt() {
        launch(access: "free")
        shot("desk free")
        tap("desk.play", until: "game.stage")
        tap("game.close", until: "desk.play")
        tap("desk.blitz", until: "offer.close")
        shot("offer")
        tap("offer.close", until: "desk.blitz")
        tap("desk.duel", until: "offer.close")
        tap("offer.close", until: "desk.free")
        tap("desk.free", until: "free.start")
        element("free.level.Hard").tap()
        shot("free play locks")
        tap("free.start", until: "offer.close")
        tap("offer.close", until: "desk.free")
        tap("desk.free", until: "free.start")
        element("free.level.Easy").tap()
        tap("free.start", until: "game.stage")
    }

    func testBuyingOpensEverything() throws {
        let store = try SKTestSession(configurationFileNamed: "Ink")
        store.resetToDefaultState()
        store.clearTransactions()
        store.disableDialogs = true
        launch(access: "free")
        tap("desk.blitz", until: "offer.close")
        // Some simulators refuse the test store (SKInternalErrorDomain 3). Then buy on a device with a sandbox account.
        try XCTSkipUnless(element("offer.buy").waitForExistence(timeout: 10), "The StoreKit test store gave no product")
        XCTAssertTrue(element("offer.buy").label.contains("2.99"), element("offer.buy").label)
        shot("offer with price")
        tap("offer.buy", until: "offer.done")
        shot("offer bought")
        tap("offer.done", until: "desk.blitz")
        tap("desk.blitz", until: "blitz.clock")
        store.clearTransactions()
    }

    func testBlitzRunsOutAndReports() {
        launch(access: "early")
        tap("desk.blitz", until: "blitz.clock")
        XCTAssertTrue(element("blitz.clue").waitForExistence(timeout: 5))
        for letter in ["E", "A", "O", "R", "S", "T", "N", "I", "L"] {
            let key = element("key.\(letter)")
            if key.exists && key.isEnabled { key.tap() }
        }
        shot("blitz")
        XCTAssertTrue(element("blitz.result").waitForExistence(timeout: 70))
        shot("blitz result")
        tap("blitz.again", until: "blitz.clock")
        tap("blitz.close", until: "desk.blitz")
        tap("desk.notebook", until: "notebook.count")
        shot("notebook")
    }

    func testDuelHasAWinner() {
        launch(access: "early")
        tap("desk.duel", until: "duel.word")
        shot("duel write")
        write("cat")
        shot("duel pass")
        tap("duel.guess", until: "game.stage")
        for letter in ["C", "A", "T"] { element("key.\(letter)").tap() }
        tap("duel.next", until: "duel.word")
        write("dog")
        tap("duel.guess", until: "game.stage")
        for letter in ["Z", "D", "O", "G"] { element("key.\(letter)").tap() }
        shot("duel over")
        tap("duel.next", until: "duel.winner")
        XCTAssertEqual(element("duel.winner").label, "Player 2 wins")
        shot("duel verdict")
        tap("duel.done", until: "desk.duel")
    }

    private func write(_ word: String) {
        element("duel.word").tap()
        element("duel.word").typeText(word)
        tap("duel.ready", until: "duel.guess")
    }

    /// Screens with the longest strings, in every language: set TEST_RUNNER_AUDIT_LANGS.
    func testAuditNewScreens() throws {
        let list = ProcessInfo.processInfo.environment["AUDIT_LANGS"] ?? ""
        try XCTSkipIf(list.isEmpty, "Set TEST_RUNNER_AUDIT_LANGS to run the audit")
        continueAfterFailure = true
        for language in list.split(separator: ",").map(String.init) {
            launch(access: "free", language: language)
            tap("desk.duel", until: "offer.close")
            shot("\(language) offer")
            tap("offer.close", until: "desk.duel")
            shot("\(language) desk")
            app.terminate()
            launch(access: "early", language: language)
            tap("desk.duel", until: "duel.word")
            shot("\(language) duel")
            tap("duel.close", until: "desk.duel")
            tap("desk.blitz", until: "blitz.clue")
            shot("\(language) blitz")
            tap("blitz.close", until: "desk.settings")
            app.terminate()
        }
    }
}
