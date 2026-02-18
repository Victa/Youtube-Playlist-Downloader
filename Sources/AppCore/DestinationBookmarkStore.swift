import Foundation

public protocol DestinationBookmarkStoring: Sendable {
    func saveDestination(_ url: URL) throws
    func loadDestination() -> URL?
}

public final class UserDefaultsDestinationBookmarkStore: DestinationBookmarkStoring, @unchecked Sendable {
    private let defaults: UserDefaults
    private let key: String

    public init(defaults: UserDefaults = .standard, key: String = "download.destination.bookmark") {
        self.defaults = defaults
        self.key = key
    }

    public func saveDestination(_ url: URL) throws {
        let data = try url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
        defaults.set(data, forKey: key)
    }

    public func loadDestination() -> URL? {
        guard let data = defaults.data(forKey: key) else {
            return nil
        }

        var isStale = false
        let resolved = try? URL(
            resolvingBookmarkData: data,
            options: [.withSecurityScope],
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        )

        guard let resolved else {
            return nil
        }

        return resolved
    }
}
