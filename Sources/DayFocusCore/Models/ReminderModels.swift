import Foundation

public struct ReminderTime: Codable, Equatable, Hashable, Comparable, Sendable {
    public let hour: Int
    public let minute: Int

    public init?(hour: Int, minute: Int) {
        guard (0...23).contains(hour), (0...59).contains(minute) else { return nil }
        self.hour = hour
        self.minute = minute
    }

    public var formatted: String {
        String(format: "%02d:%02d", hour, minute)
    }

    public var minutesSinceMidnight: Int {
        hour * 60 + minute
    }

    public static func < (lhs: ReminderTime, rhs: ReminderTime) -> Bool {
        lhs.minutesSinceMidnight < rhs.minutesSinceMidnight
    }

    public func date(on dateKey: String, timeZone: TimeZone) -> Date? {
        let parts = dateKey.split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2]) else {
            return nil
        }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        return cal.date(from: DateComponents(
            timeZone: timeZone,
            year: year,
            month: month,
            day: day,
            hour: hour,
            minute: minute,
            second: 0
        ))
    }

    /// Parses direct time input from a reminder editor:
    /// `10:00`, `9:30`, `10：00`, `1000`, `930`, `10`, `10点`, `10点半`, `10点30`, `10点30分`, optional leading `@`.
    public static func parseInput(_ raw: String) -> ReminderTime? {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("@") {
            s = String(s.dropFirst()).trimmingCharacters(in: .whitespaces)
        }
        guard !s.isEmpty else { return nil }

        // Normalize full-width colon to ASCII colon
        s = s.replacingOccurrences(of: "：", with: ":")

        // Chinese phrasing: "10点", "10点半", "10点30", "10点30分", "9点05分"
        if let regex = try? NSRegularExpression(pattern: "^(\\d{1,2})\\s*[点點]\\s*(半|(\\d{1,2})\\s*分?)?$"),
           let match = regex.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)),
           let hourRange = Range(match.range(at: 1), in: s),
           let h = Int(s[hourRange]) {
            if let suffixRange = Range(match.range(at: 2), in: s) {
                let suffix = String(s[suffixRange])
                if suffix == "半" {
                    return ReminderTime(hour: h, minute: 30)
                }
                if let minRange = Range(match.range(at: 3), in: s), let m = Int(s[minRange]) {
                    return ReminderTime(hour: h, minute: m)
                }
            }
            return ReminderTime(hour: h, minute: 0)
        }

        // Colon format: "9:30", "10:00"
        if let regex = try? NSRegularExpression(pattern: "^(\\d{1,2}):(\\d{2})$"),
           let match = regex.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)),
           let hRange = Range(match.range(at: 1), in: s),
           let mRange = Range(match.range(at: 2), in: s),
           let h = Int(s[hRange]),
           let m = Int(s[mRange]) {
            return ReminderTime(hour: h, minute: m)
        }

        // Pure digits: "10" -> 10:00, "930" -> 09:30, "1030" -> 10:30
        if s.allSatisfy(\.isNumber) {
            switch s.count {
            case 1, 2:
                if let h = Int(s) {
                    return ReminderTime(hour: h, minute: 0)
                }
            case 3:
                if let h = Int(s.prefix(1)), let m = Int(s.suffix(2)) {
                    return ReminderTime(hour: h, minute: m)
                }
            case 4:
                if let h = Int(s.prefix(2)), let m = Int(s.suffix(2)) {
                    return ReminderTime(hour: h, minute: m)
                }
            default:
                break
            }
        }

        return nil
    }

    /// Extracts an inline `@HH:mm` / `@H:mm` / `@HH：mm` / `@HH` reminder token from text.
    /// Avoids false positives on emails (`alice@12.com`), URLs (`https://example.com/@12`), invalid times (`@25:00`, `@10:99`), or numbers (`@100`).
    public static func extractAtToken(from raw: String) -> (text: String, reminder: ReminderTime?) {
        let pattern = "(?<![A-Za-z0-9._%+/:-])@([01]?\\d|2[0-3])(?:[:：]([0-5]\\d))?(?![A-Za-z0-9._:/：-])"
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return (raw.trimmingCharacters(in: .whitespacesAndNewlines), nil)
        }
        let matches = regex.matches(in: raw, range: NSRange(raw.startIndex..., in: raw))
        guard let match = matches.last,
              let fullRange = Range(match.range, in: raw),
              let hourRange = Range(match.range(at: 1), in: raw),
              let hour = Int(raw[hourRange]) else {
            return (raw.trimmingCharacters(in: .whitespacesAndNewlines), nil)
        }

        let minute: Int
        if let minRange = Range(match.range(at: 2), in: raw), let parsedMin = Int(raw[minRange]) {
            minute = parsedMin
        } else {
            minute = 0
        }

        guard let reminder = ReminderTime(hour: hour, minute: minute) else {
            return (raw.trimmingCharacters(in: .whitespacesAndNewlines), nil)
        }

        var updated = raw
        updated.removeSubrange(fullRange)
        // Collapse consecutive spaces and space before punctuation caused by removing the token
        let collapsed = updated
            .replacingOccurrences(of: "[ \\t]{2,}", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "[ \\t]+([,.;!?，。；！？])", with: "$1", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return (collapsed, reminder)
    }

    /// Computes a ReminderTime offset from `date` in `timeZone` (clamped to 23:59 of the same day).
    public static func adding(minutes: Int, to date: Date, timeZone: TimeZone) -> ReminderTime {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let comps = cal.dateComponents([.hour, .minute], from: date)
        let baseMinutes = (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
        let targetMinutes = min(23 * 60 + 59, max(0, baseMinutes + minutes))
        return ReminderTime(hour: targetMinutes / 60, minute: targetMinutes % 60) ?? ReminderTime(hour: 23, minute: 59)!
    }

    /// Detects an active trailing `@...` reminder mention while the user is typing
    /// (e.g. `"开会 @"`, `"开会 @14"`, `"开会 @14:"`, `"开会 @14:30"`). Ignores emails (`alice@`) and URLs (`/@12`).
    public static func activeMention(in raw: String) -> ReminderMentionMatch? {
        let pattern = "(?<![A-Za-z0-9._%+/:-])@([0-9:：点點半分]{0,6})$"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: raw, range: NSRange(raw.startIndex..., in: raw)),
              let fullRange = Range(match.range, in: raw),
              let queryRange = Range(match.range(at: 1), in: raw) else {
            return nil
        }

        let query = String(raw[queryRange])
        let normalized = query.replacingOccurrences(of: "：", with: ":")
        let isComplete = normalized.range(of: "^([01]?\\d|2[0-3]):[0-5]\\d$", options: .regularExpression) != nil
        return ReminderMentionMatch(tokenRange: fullRange, query: query, isCompleteClockTime: isComplete)
    }

    /// Generates 4 smart reminder time suggestions for an active `@` mention query:
    /// - Empty query (`@`): `+15m`, `+30m`, `+60m`, and next whole hour.
    /// - Digit/hour query (`@6`, `@06`, `@14`, `@6:`): `HH:00`, `HH:15`, `HH:30`, `HH:45`.
    public static func suggestions(
        forQuery rawQuery: String,
        now: Date,
        timeZone: TimeZone,
        limit: Int = 4
    ) -> [ReminderSuggestion] {
        let q = rawQuery
            .trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: "：", with: ":")

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let comps = cal.dateComponents([.hour, .minute], from: now)
        let nowHour = comps.hour ?? 0

        var results: [ReminderSuggestion] = []
        var seen = Set<ReminderTime>()

        func appendUnique(_ time: ReminderTime?, kind: ReminderSuggestion.Kind = .exact, subtitle: String? = nil) {
            guard let time, !seen.contains(time) else { return }
            seen.insert(time)
            results.append(ReminderSuggestion(time: time, kind: kind, subtitle: subtitle))
        }

        if q.isEmpty {
            let nowMinute = comps.minute ?? 0
            let baseMinutes = nowHour * 60 + nowMinute
            let endOfDayMinutes = 23 * 60 + 59
            for offset in [15, 30, 60] where baseMinutes + offset <= endOfDayMinutes {
                appendUnique(
                    ReminderTime.adding(minutes: offset, to: now, timeZone: timeZone),
                    kind: .relative(minutes: offset),
                    subtitle: "+\(offset)m"
                )
            }

            var nextHour = nowHour + 1
            while nextHour <= 23 {
                if let candidate = ReminderTime(hour: nextHour, minute: 0), !seen.contains(candidate) {
                    appendUnique(candidate, kind: .nextHour, subtitle: nil)
                    break
                }
                nextHour += 1
            }
            if results.count < 4, let endOfDay = ReminderTime(hour: 23, minute: 59), !seen.contains(endOfDay) {
                appendUnique(endOfDay, kind: .nextHour, subtitle: nil)
            }
            return Array(results.prefix(limit))
        }

        // Colon format: "6:", "06:", "14:", "14:2", "14:30"
        if q.contains(":") {
            let parts = q.split(separator: ":", omittingEmptySubsequences: false)
            if parts.count == 2, let h = Int(parts[0]), (0...23).contains(h) {
                let minPart = String(parts[1])
                if minPart.isEmpty {
                    for m in [0, 15, 30, 45] {
                        appendUnique(ReminderTime(hour: h, minute: m))
                    }
                } else if minPart.count == 1, let d = Int(minPart), (0...5).contains(d) {
                    appendUnique(ReminderTime(hour: h, minute: d * 10))
                    appendUnique(ReminderTime(hour: h, minute: d * 10 + 5))
                } else if minPart.count == 2, let m = Int(minPart), (0...59).contains(m) {
                    appendUnique(ReminderTime(hour: h, minute: m))
                }
            }
            return Array(results.prefix(limit))
        }

        // Chinese phrasing: "6点", "10点半", "10点30"
        if q.contains("点") || q.contains("點") {
            if let exact = ReminderTime.parseInput(q) {
                appendUnique(exact)
                if q.hasSuffix("点") || q.hasSuffix("點") {
                    for m in [15, 30, 45] {
                        appendUnique(ReminderTime(hour: exact.hour, minute: m))
                    }
                }
            }
            return Array(results.prefix(limit))
        }

        // Pure digit queries
        if q.allSatisfy(\.isNumber) {
            switch q.count {
            case 1, 2:
                if let h = Int(q), (0...23).contains(h) {
                    for m in [0, 15, 30, 45] {
                        appendUnique(ReminderTime(hour: h, minute: m))
                    }
                }

            case 3:
                if let h2 = Int(q.prefix(2)), (0...23).contains(h2),
                   let mTens = Int(q.suffix(1)), (0...5).contains(mTens) {
                    appendUnique(ReminderTime(hour: h2, minute: mTens * 10))
                    appendUnique(ReminderTime(hour: h2, minute: mTens * 10 + 5))
                }
                if let h1 = Int(q.prefix(1)), let m2 = Int(q.suffix(2)), (0...59).contains(m2) {
                    appendUnique(ReminderTime(hour: h1, minute: m2))
                }

            case 4:
                if let exact = ReminderTime.parseInput(q) {
                    appendUnique(exact)
                }

            default:
                break
            }
        }

        return Array(results.prefix(limit))
    }
}

public struct ReminderMentionMatch: Equatable, Sendable {
    public let tokenRange: Range<String.Index>
    public let query: String
    public let isCompleteClockTime: Bool

    public init(tokenRange: Range<String.Index>, query: String, isCompleteClockTime: Bool) {
        self.tokenRange = tokenRange
        self.query = query
        self.isCompleteClockTime = isCompleteClockTime
    }
}

public struct ReminderSuggestion: Equatable, Hashable, Identifiable, Sendable {
    public enum Kind: Equatable, Hashable, Sendable {
        case relative(minutes: Int)
        case nextHour
        case exact
    }

    public let time: ReminderTime
    public let kind: Kind
    public let subtitle: String?

    public var id: String { "\(time.formatted)|\(subtitle ?? "")|\(kind)" }

    public init(time: ReminderTime, kind: Kind = .exact, subtitle: String? = nil) {
        self.time = time
        self.kind = kind
        self.subtitle = subtitle
    }
}

public struct RoutineItem: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var text: String
    public var reminderTime: ReminderTime?

    public init(
        id: UUID = UUID(),
        text: String,
        reminderTime: ReminderTime? = nil
    ) {
        self.id = id
        self.text = text
        self.reminderTime = reminderTime
    }
}

public struct ActiveReminder: Equatable, Identifiable, Sendable {
    public enum Target: Equatable, Hashable, Sendable {
        case big3(UUID)
        case inbox(UUID)
    }

    public let target: Target
    public let itemID: UUID
    public let isBig3: Bool
    public let text: String
    public let reminderTime: ReminderTime
    public let triggerDate: Date

    public var id: String {
        "\(isBig3 ? "big3" : "inbox"):\(itemID.uuidString):\(reminderTime.formatted)"
    }

    public init(
        target: Target,
        itemID: UUID,
        isBig3: Bool,
        text: String,
        reminderTime: ReminderTime,
        triggerDate: Date
    ) {
        self.target = target
        self.itemID = itemID
        self.isBig3 = isBig3
        self.text = text
        self.reminderTime = reminderTime
        self.triggerDate = triggerDate
    }
}
