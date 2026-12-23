//
//  Moves.swift
//  InkEngine
//
//  What the player did in a word, in order. A word left halfway is stored as
//  its moves and played back, so closing the app or the screen never gives a
//  second first try.
//

import Foundation

public enum Move: Equatable, Codable, Sendable {
    case guess(String)
    case power(String)

    public init(letter: Character) { self = .guess(String(letter)) }
    public init(powerUp: PowerUp) { self = .power(powerUp.rawValue) }

    var powerUp: PowerUp? {
        if case .power(let name) = self { PowerUp(rawValue: name) } else { nil }
    }
}

extension GameEngine {
    /// The same word with `moves` already played. `ink` is what the player has now, after paying
    /// for the power-ups in `moves`; the replay pays for them again from a refunded balance.
    public static func resumed(word: String, lives: Int, ink: Int, powerUpsAllowed: Bool, locale: Locale, alphabet: [Character], moves: [Move]) -> GameEngine {
        let spent = moves.compactMap(\.powerUp).map(\.inkCost).reduce(0, +)
        var engine = GameEngine(word: word, lives: lives, ink: ink + spent, powerUpsAllowed: powerUpsAllowed, locale: locale, alphabet: alphabet)
        for move in moves {
            switch move {
            case .guess(let letter):
                if let letter = letter.first { engine.guess(letter) }
            case .power:
                if let powerUp = move.powerUp { _ = try? engine.use(powerUp) }
            }
        }
        return engine
    }
}
