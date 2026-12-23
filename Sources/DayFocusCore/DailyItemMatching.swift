import Foundation

/// Decides which known item each line of a file saved elsewhere continues.
///
/// Block IDs settle it where they exist. Other lines are lined up in order, so of two tasks with the same words each
/// keeps its own place, and whatever is left over counts as moved.
struct DailyItemMatching {
    /// An item in the last synced file.
    struct Known {
        let block: DailyItemBlock
        /// What it says here now; `nil` once deleted here.
        let current: DailyItemValue?
    }

    private static let sameItemSimilarity = 0.5
    /// Each kind of match outweighs any number of the next, up to files of thousands of items.
    private static let exactScore = 1_000_000_000
    private static let rewordedScore = 100_000

    private(set) var matches: [UUID: UUID] = [:]
    private var known: [Known]
    private var incoming: [DailyItemBlock]

    /// `created` items were added here since the last sync, so the same words added elsewhere mean the same item.
    static func matches(_ incoming: [DailyItemBlock], known: [Known], created: [DailyItemEntry]) -> [UUID: UUID] {
        var matching = DailyItemMatching(known: known, incoming: incoming)
        matching.matchBlockIDs()
        for section in DailySection.allCases {
            matching.align(section, created: created.filter { $0.value.section == section })
        }
        matching.matchLeftovers { $0.block.value.isWritten(like: $1.value) }
        matching.matchCreated(created)
        matching.matchLeftovers { $0.block.value.section == $1.value.section && isRewording($0.block.value.text, $1.value.text) }
        matching.matchLeftovers { $0.block.value.text == $1.value.text }
        return matching.matches
    }

    private init(known: [Known], incoming: [DailyItemBlock]) {
        self.known = known
        self.incoming = incoming
    }

    private mutating func pair(_ pairs: [(known: UUID, incoming: UUID)]) {
        guard !pairs.isEmpty else { return }
        for pair in pairs { matches[pair.incoming] = pair.known }
        let taken = Set(pairs.map(\.known))
        known.removeAll { taken.contains($0.block.id) }
        incoming.removeAll { matches[$0.id] != nil }
    }

    private mutating func matchBlockIDs() {
        var owners: [String: UUID] = [:]
        for item in known {
            if let blockID = item.block.blockID, owners[blockID] == nil { owners[blockID] = item.block.id }
        }
        pair(incoming.compactMap { item in
            item.blockID.flatMap { owners.removeValue(forKey: $0) }.map { ($0, item.id) }
        })
    }

    private mutating func matchCreated(_ created: [DailyItemEntry]) {
        var open = created
        pair(incoming.compactMap { item in
            guard let index = open.firstIndex(where: { $0.value.isWritten(like: item.value) }) else { return nil }
            return (open.remove(at: index).id, item.id)
        })
    }

    private mutating func matchLeftovers(where fits: (Known, DailyItemBlock) -> Bool) {
        for item in incoming {
            let candidates = known.filter { Self.canContinue($0, item) && fits($0, item) }
            // `max(by:)` returns the last of equals; the first is the one the user sees on top.
            if let best = candidates.reversed().max(by: { Self.preference($0, item) < Self.preference($1, item) }) {
                pair([(best.block.id, item.id)])
            }
        }
    }

    // MARK: - Alignment

    /// Longest common subsequence that also pairs rewordings, but only of words one side has more of than the other.
    private mutating func align(_ section: DailySection, created: [DailyItemEntry]) {
        let old = known.filter { $0.block.value.section == section }
        let new = incoming.filter { $0.value.section == section }
        guard !old.isEmpty, !new.isEmpty else { return }

        // Comparing numbers instead of texts keeps this off the list of things a long note makes slow.
        var numbers: [String: Int] = [:]
        func number(_ value: DailyItemValue) -> Int {
            let text = value.writtenText
            if let known = numbers[text] { return known }
            numbers[text] = numbers.count
            return numbers.count - 1
        }
        let oldTexts = old.map { number($0.block.value) }
        let newTexts = new.map { number($0.value) }
        let createdTexts = created.map { number($0.value) }
        var surplus = [Int](repeating: 0, count: numbers.count)
        for text in newTexts { surplus[text] += 1 }
        for text in oldTexts { surplus[text] -= 1 }
        for text in createdTexts where surplus[text] > 0 { surplus[text] -= 1 }

        func score(_ row: Int, _ column: Int) -> Int? {
            let isExact = oldTexts[row] == newTexts[column]
            guard isExact || (surplus[oldTexts[row]] < 0 && surplus[newTexts[column]] > 0),
                  Self.canContinue(old[row], new[column]),
                  isExact || Self.isRewording(old[row].block.value.text, new[column].value.text) else { return nil }
            return (isExact ? Self.exactScore : Self.rewordedScore) + Self.preference(old[row], new[column])
        }

        let width = new.count + 1
        var best = [Int](repeating: 0, count: (old.count + 1) * width)
        for row in old.indices.reversed() {
            for column in new.indices.reversed() {
                let skip = max(best[(row + 1) * width + column], best[row * width + column + 1])
                let paired = score(row, column).map { $0 + best[(row + 1) * width + column + 1] } ?? 0
                best[row * width + column] = max(skip, paired)
            }
        }

        var pairs: [(known: UUID, incoming: UUID)] = []
        var row = 0, column = 0
        while row < old.count, column < new.count {
            let total = best[row * width + column]
            if let paired = score(row, column), paired + best[(row + 1) * width + column + 1] == total {
                pairs.append((old[row].block.id, new[column].id))
                row += 1
                column += 1
            } else if best[(row + 1) * width + column] == total {
                row += 1
            } else {
                column += 1
            }
        }
        pair(pairs)
    }

    private static func canContinue(_ item: Known, _ line: DailyItemBlock) -> Bool {
        guard let old = item.block.blockID, let new = line.blockID else { return true }
        return old == new
    }

    /// Between lines with the same words: the identical line first, then the item changed here, because taking the
    /// other one would bring a row deleted elsewhere back.
    private static func preference(_ item: Known, _ line: DailyItemBlock) -> Int {
        let isSameLine = item.block.lines[0].hasSameBytes(as: line.lines[0]) ? 4 : 0
        guard let current = item.current else { return isSameLine }
        return isSameLine + (current != item.block.value ? 2 : 1)
    }

    private static func isRewording(_ old: String, _ new: String) -> Bool {
        if old.hasPrefix(new) || new.hasPrefix(old) { return true }
        let shorter = min(old.count, new.count)
        let prefix = zip(old, new).prefix { $0 == $1 }.count
        let suffix = min(zip(old.reversed(), new.reversed()).prefix { $0 == $1 }.count, shorter - prefix)
        return Double(prefix + suffix) >= Double(max(old.count, new.count)) * sameItemSimilarity
    }
}

extension DailyItemValue {
    /// Only Notes keep line breaks in the file, so a multi-line item reads back as one line without having changed.
    fileprivate var writtenText: String {
        section == .notes ? text : text.replacingOccurrences(of: "\n", with: " ")
    }

    func isWritten(like other: DailyItemValue) -> Bool {
        section == other.section && (text == other.text || writtenText == other.writtenText)
    }
}
