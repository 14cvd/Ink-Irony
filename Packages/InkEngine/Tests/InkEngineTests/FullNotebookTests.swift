//
//  FullNotebookTests.swift
//  InkEngineTests
//

import Foundation
import Testing
@testable import InkEngine

struct ResumeTests {
    private let en = Locale(identifier: "en")
    private let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")

    private func resumed(_ moves: [Move], ink: Int = 100, word: String = "PIANO") -> GameEngine {
        .resumed(word: word, lives: 6, ink: ink, powerUpsAllowed: true, locale: en, alphabet: alphabet, moves: moves)
    }

    @Test func mistakesAndHitsSurviveLeaving() {
        let engine = resumed([.init(letter: "Z"), .init(letter: "P"), .init(letter: "Q")])
        #expect(engine.misses == ["Z", "Q"])
        #expect(engine.hits == ["P"])
        #expect(engine.livesLeft == 4)
        #expect(engine.status == .playing)
    }

    @Test func replayMatchesTheLiveGameExactly() throws {
        var live = GameEngine(word: "PIANO", lives: 6, ink: 100, locale: en, alphabet: alphabet)
        live.guess("Z"); live.guess("P"); live.guess("I")
        try live.use(.eraser)
        try live.use(.hint)
        try live.use(.reveal)
        live.guess("N")
        let moves: [Move] = [.init(letter: "Z"), .init(letter: "P"), .init(letter: "I"), .init(powerUp: .eraser), .init(powerUp: .hint), .init(powerUp: .reveal), .init(letter: "N")]
        let replay = resumed(moves, ink: live.ink)
        #expect(replay.ink == 10)
        #expect(replay.ink == live.ink)
        #expect(replay.slots == live.slots)
        #expect(replay.letterPoints == live.letterPoints)
        #expect(replay.powerUpsUsed == live.powerUpsUsed)
        #expect(replay.erased == live.erased)
        #expect(replay.isHintShown)
    }

    @Test func movesSurviveJSON() throws {
        let moves: [Move] = [.init(letter: "Ə"), .init(powerUp: .reveal), .init(letter: "İ")]
        let data = try JSONEncoder().encode(moves)
        #expect(try JSONDecoder().decode([Move].self, from: data) == moves)
    }
}

struct WordDifficultyTests {
    private let list = ["TOAST", "STONE", "ROAST", "EAST", "RATE", "TEAR", "SEAT", "ORANGE", "STEREO", "NOTES", "RESTAURANT", "ASTRONAUT", "JAZZ", "QUIZ"]

    @Test func shortRareWordIsHarderThanLongCommonWord() {
        let difficulty = WordDifficulty(words: list)
        #expect(difficulty.percentile("JAZZ") > difficulty.percentile("RESTAURANT"))
        #expect(difficulty.percentile("QUIZ") > difficulty.percentile("ASTRONAUT"))
    }

    @Test func percentilesStayInRangeAndDoNotDependOnOrder() {
        let a = WordDifficulty(words: list), b = WordDifficulty(words: list.reversed())
        for word in list {
            #expect((0..<1).contains(a.percentile(word)))
            #expect(a.percentile(word) == b.percentile(word))
        }
    }

    @Test func emptyListDoesNotCrash() {
        #expect(WordDifficulty(words: []).percentile("PIANO") == 0)
    }
}

struct AccessRuleTests {
    private let before = AccessRule.cutoff.addingTimeInterval(-1)
    private let after = AccessRule.cutoff

    @Test func cutoffIsTheEndOf2026() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: -12 * 3600)!
        #expect(calendar.dateComponents([.year, .month, .day, .hour], from: AccessRule.cutoff) == DateComponents(year: 2027, month: 1, day: 1, hour: 0))
    }

    @Test func earlyPlayersKeepEverything() {
        #expect(AccessRule.access(owned: false, firstDownload: before, isProduction: true) == .early)
        #expect(Access.early.isFull)
    }

    @Test func laterPlayersGetTheFreePartUntilTheyBuy() {
        #expect(AccessRule.access(owned: false, firstDownload: after, isProduction: true) == .free)
        #expect(AccessRule.access(owned: true, firstDownload: after, isProduction: true) == .owned)
        #expect(!Access.free.isFull)
    }

    @Test func reviewersSeeTheOffer() {
        #expect(AccessRule.access(owned: false, firstDownload: before, isProduction: false) == .free)
        #expect(AccessRule.access(owned: true, firstDownload: before, isProduction: false) == .owned)
    }

    @Test func noAnswerFromTheStoreNeverLocks() {
        #expect(AccessRule.access(owned: false, firstDownload: nil, isProduction: true) == .unknown)
        #expect(Access.unknown.isFull)
    }
}
