//
//  WordDifficulty.swift
//  InkEngine
//
//  How hard a word is to guess letter by letter. Length is a poor measure: a
//  long word has many common letters to hit, a short one (JAZZ) may have none.
//  The model is a player who tries the commonest letters of the language first
//  and recognises the word once about two thirds of its letters are open.
//

import Foundation

public struct WordDifficulty: Sendable {
    /// Letter -> 0 for the commonest letter of the word list, 1 for the next one...
    private let rank: [Character: Int]
    /// Every score in the list, ascending.
    private let scores: [Double]

    /// `words` is the whole list of one language, already spelled in keyboard letters.
    public init(words: [String]) {
        var counts: [Character: Int] = [:]
        for word in words {
            for letter in Set(word.filter(\.isLetter)) { counts[letter, default: 0] += 1 }
        }
        // Ties are broken by the letter, so the order is the same on every launch.
        let order = counts.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }
        let rank = Dictionary(uniqueKeysWithValues: order.enumerated().map { ($1.key, $0) })
        self.rank = rank
        scores = words.map { Self.score($0, rank: rank) }.sorted()
    }

    /// Wrong guesses the model player makes before recognising the word, plus a fraction
    /// that puts words with fewer different letters higher.
    public func score(_ word: String) -> Double { Self.score(word, rank: rank) }

    /// Share of the list that is easier than this word: 0 for the easiest, near 1 for the hardest.
    public func percentile(_ word: String) -> Double {
        guard !scores.isEmpty else { return 0 }
        let value = score(word)
        var low = 0, high = scores.count
        while low < high {
            let middle = (low + high) / 2
            if scores[middle] < value { low = middle + 1 } else { high = middle }
        }
        return Double(low) / Double(scores.count)
    }

    private static func score(_ word: String, rank: [Character: Int]) -> Double {
        let ranks = Set(word.filter(\.isLetter)).map { rank[$0] ?? rank.count }.sorted()
        guard !ranks.isEmpty else { return 0 }
        let needed = max((ranks.count * 2 + 2) / 3, min(ranks.count, 3))
        let misses = ranks[needed - 1] + 1 - needed
        return Double(misses) + 1 / Double(ranks.count + 1)
    }
}
