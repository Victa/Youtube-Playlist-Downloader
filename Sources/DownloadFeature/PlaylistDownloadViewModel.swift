import AppCore
import Foundation
import Observation
import PlaylistDomain

public struct ConsoleEntry: Identifiable, Sendable, Equatable {
    public enum Level: String, CaseIterable, Sendable {
        case info
        case warning
        case error
    }

    public let id: UUID
    public let timestamp: Date
    public let level: Level
    public let message: String

    public init(id: UUID = UUID(), timestamp: Date = Date(), level: Level, message: String) {
        self.id = id
        self.timestamp = timestamp
        self.level = level
        self.message = message
    }
}

public enum ConsoleFilter: String, CaseIterable, Sendable {
    case all = "All"
    case info = "Info"
    case warning = "Warnings"
    case error = "Errors"
}

@MainActor
@Observable
public final class PlaylistDownloadViewModel {
    public var playlistURLText: String = ""
    public var destinationFolder: URL?
    public var isDownloading = false
    public var isCancelling = false
    public var progressText = "Idle"
    public var progressValue: Double = 0
    public var currentTrackText = "-"
    public var selectedFilter: ConsoleFilter = .all
    public var autoScrollEnabled = true
    public private(set) var consoleEntries: [ConsoleEntry] = []

    private let downloadService: any PlaylistDownloadServicing
    private let logger: Logger
    private let destinationBookmarkStore: DestinationBookmarkStoring?
    private let maxConsoleEntries = 2_000
    private var downloadTask: Task<Void, Never>?

    public init(
        downloadService: any PlaylistDownloadServicing,
        logger: Logger,
        destinationBookmarkStore: DestinationBookmarkStoring? = nil
    ) {
        self.downloadService = downloadService
        self.logger = logger
        self.destinationBookmarkStore = destinationBookmarkStore

        restoreDestinationIfAvailable()
    }

    public var canStartDownload: Bool {
        !isDownloading && !playlistURLText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && destinationFolder != nil
    }

    public var filteredConsoleEntries: [ConsoleEntry] {
        switch selectedFilter {
        case .all:
            consoleEntries
        case .info:
            consoleEntries.filter { $0.level == .info }
        case .warning:
            consoleEntries.filter { $0.level == .warning }
        case .error:
            consoleEntries.filter { $0.level == .error }
        }
    }

    public func pickDestination(_ url: URL) {
        destinationFolder = url
        _ = url.startAccessingSecurityScopedResource()
        saveDestinationBookmark(url)
        appendConsole("Destination selected: \(url.path)", level: .info)
    }

    public func startDownload() {
        guard !isDownloading else {
            appendConsole("A download is already running.", level: .warning)
            return
        }

        guard
            let destinationFolder,
            let playlistURL = normalizedPlaylistURL(from: playlistURLText)
        else {
            appendConsole("Invalid URL or destination.", level: .error)
            return
        }

        isDownloading = true
        isCancelling = false
        progressText = "Preparing..."
        progressValue = 0
        currentTrackText = "-"

        let request = PlaylistDownloadRequest(playlistURL: playlistURL, destinationFolder: destinationFolder)

        downloadTask = Task {
            do {
                let stream = await downloadService.downloadPlaylist(request: request)
                for try await event in stream {
                    handle(event)
                }
            } catch {
                appendConsole("Error: \(error.localizedDescription)", level: .error)
            }

            isCancelling = false
            isDownloading = false
            downloadTask = nil
        }
    }

    public func cancelDownload() {
        guard isDownloading, !isCancelling else { return }

        isCancelling = true
        progressText = "Cancelling..."
        appendConsole("Cancellation requested.", level: .warning)

        downloadTask?.cancel()
        Task {
            await downloadService.cancelCurrentDownload()
        }
    }

    public func clearConsole() {
        consoleEntries.removeAll()
    }

    private func restoreDestinationIfAvailable() {
        guard let destination = destinationBookmarkStore?.loadDestination() else {
            return
        }

        destinationFolder = destination
        _ = destination.startAccessingSecurityScopedResource()
    }

    private func saveDestinationBookmark(_ url: URL) {
        do {
            try destinationBookmarkStore?.saveDestination(url)
        } catch {
            appendConsole("Failed to save destination bookmark: \(error.localizedDescription)", level: .warning)
        }
    }

    private func handle(_ event: PlaylistDownloadEvent) {
        switch event {
        case let .log(message):
            appendConsole(message, level: .info)
            logger.log(.init(level: .info, message: message))
        case let .progress(progress):
            switch progress {
            case .preparing:
                progressText = "Preparing..."
            case let .track(index, total):
                if let total {
                    progressText = "Track \(index) of \(total)"
                    progressValue = (Double(index) / Double(total)) * 100
                } else {
                    progressText = "Track \(index)"
                }
            case let .percent(value):
                progressText = String(format: "%.1f%%", value)
                progressValue = value
            case .completed:
                progressText = "Completed"
                progressValue = 100
            }
        case let .trackStarted(track):
            currentTrackText = track.title
            appendConsole("Started: \(track.title)", level: .info)
        case let .trackFinished(track):
            appendConsole("Finished: \(track.title)", level: .info)
        case let .retrying(attempt, reason):
            if let attempt {
                appendConsole("Retry \(attempt): \(reason ?? "")", level: .warning)
            } else {
                appendConsole("Retrying: \(reason ?? "")", level: .warning)
            }
        case let .failedTrack(title, error):
            appendConsole("Failed: \(title ?? "Unknown") - \(error)", level: .error)
        }
    }

    private func appendConsole(_ message: String, level: ConsoleEntry.Level) {
        let entry = ConsoleEntry(level: level, message: message)
        consoleEntries.append(entry)
        if consoleEntries.count > maxConsoleEntries {
            consoleEntries.removeFirst(consoleEntries.count - maxConsoleEntries)
        }
    }

    private func normalizedPlaylistURL(from text: String) -> URL? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if
            let directURL = URL(string: trimmed),
            directURL.scheme?.hasPrefix("http") == true
        {
            return directURL
        }

        guard let httpsURL = URL(string: "https://\(trimmed)") else {
            return nil
        }

        return httpsURL.scheme?.hasPrefix("http") == true ? httpsURL : nil
    }
}
