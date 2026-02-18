import Foundation

public struct LogEntry: Sendable, Equatable {
    public enum Level: String, Sendable {
        case info
        case warning
        case error
    }

    public let timestamp: Date
    public let level: Level
    public let message: String

    public init(timestamp: Date = Date(), level: Level, message: String) {
        self.timestamp = timestamp
        self.level = level
        self.message = message
    }
}

public protocol Logger: Sendable {
    func log(_ entry: LogEntry)
}

public actor ConsoleLogStore {
    private var entries: [LogEntry] = []

    public init() {}

    public func append(_ entry: LogEntry) {
        entries.append(entry)
    }

    public func snapshot() -> [LogEntry] {
        entries
    }
}

public struct StoreLogger: Logger {
    private let store: ConsoleLogStore

    public init(store: ConsoleLogStore) {
        self.store = store
    }

    public func log(_ entry: LogEntry) {
        Task {
            await store.append(entry)
        }
    }
}
