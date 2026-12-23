import Foundation

public enum InboxKind: String, Codable, Sendable, CaseIterable {
    case note
    case todo
}

public enum InboxFilter: String, Sendable, CaseIterable {
    case all
    case todo
    case note
}

public struct Big3Item: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var text: String
    public var isDone: Bool
    public var isFocused: Bool
    public var sourceKind: InboxKind
    public var reminderTime: ReminderTime?
    public var createdAt: Date
    public var completedAt: Date?

    public init(
        id: UUID = UUID(),
        text: String,
        isDone: Bool = false,
        isFocused: Bool = false,
        sourceKind: InboxKind = .todo,
        reminderTime: ReminderTime? = nil,
        createdAt: Date = Date(),
        completedAt: Date? = nil
    ) {
        self.id = id
        self.text = text
        self.isDone = isDone
        self.isFocused = isDone ? false : isFocused
        self.sourceKind = sourceKind
        self.reminderTime = reminderTime
        self.createdAt = createdAt
        self.completedAt = completedAt
    }

    /// Keeps the ID, so the item stays bound to its own line in the file as it moves between sections.
    init(pinning item: InboxItem) {
        let isTodo = item.kind == .todo
        self.init(
            id: item.id,
            text: item.text,
            isDone: isTodo && item.isDone,
            sourceKind: item.kind,
            reminderTime: isTodo ? item.reminderTime : nil,
            createdAt: item.createdAt,
            completedAt: item.completedAt
        )
    }
}

public struct InboxItem: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var kind: InboxKind
    public var text: String
    public var isDone: Bool
    public var reminderTime: ReminderTime?
    public var createdAt: Date
    public var completedAt: Date?

    public init(
        id: UUID = UUID(),
        kind: InboxKind,
        text: String,
        isDone: Bool = false,
        reminderTime: ReminderTime? = nil,
        createdAt: Date = Date(),
        completedAt: Date? = nil
    ) {
        self.id = id
        self.kind = kind
        self.text = text
        self.isDone = isDone
        self.reminderTime = kind == .todo ? reminderTime : nil
        self.createdAt = createdAt
        self.completedAt = completedAt
    }

    /// Keeps the ID for the same reason as `Big3Item.init(pinning:)`.
    init(unpinning item: Big3Item) {
        let isTodo = item.sourceKind == .todo
        self.init(
            id: item.id,
            kind: item.sourceKind,
            text: item.text,
            isDone: isTodo && item.isDone,
            reminderTime: isTodo ? item.reminderTime : nil,
            createdAt: item.createdAt,
            completedAt: isTodo ? item.completedAt : nil
        )
    }
}

public struct DayArchive: Identifiable, Equatable, Sendable {
    public var id: String { dateKey }
    public let dateKey: String
    public let fileURL: URL
    public let big3: [Big3Item]
    public let inbox: [InboxItem]

    public init(
        dateKey: String,
        fileURL: URL,
        big3: [Big3Item],
        inbox: [InboxItem]
    ) {
        self.dateKey = dateKey
        self.fileURL = fileURL
        self.big3 = big3
        self.inbox = inbox
    }

    public var completedBig3Count: Int {
        big3.filter(\.isDone).count
    }

    public var isEmpty: Bool {
        big3.isEmpty && inbox.isEmpty
    }
}

public struct MorningCarryover: Equatable, Sendable {
    public let fromDateKey: String
    public let unfinishedBig3: [Big3Item]
    public let unfinishedTodos: [InboxItem]

    public init(
        fromDateKey: String,
        unfinishedBig3: [Big3Item],
        unfinishedTodos: [InboxItem]
    ) {
        self.fromDateKey = fromDateKey
        self.unfinishedBig3 = unfinishedBig3
        self.unfinishedTodos = unfinishedTodos
    }

    public var totalCount: Int {
        unfinishedBig3.count + unfinishedTodos.count
    }
}
