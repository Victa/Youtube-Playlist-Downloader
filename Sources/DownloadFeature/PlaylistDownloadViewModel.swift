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
    private var activeDownloadToken: UUID?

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
        let downloadToken = UUID()
        activeDownloadToken = downloadToken

        let request = PlaylistDownloadRequest(playlistURL: playlistURL, destinationFolder: destinationFolder)

        downloadTask = Task {
            do {
                let stream = await downloadService.downloadPlaylist(request: request)
                for try await event in stream {
                    guard activeDownloadToken == downloadToken else {
                        return
                    }
                    handle(event)
                }
            } catch {
                guard activeDownloadToken == downloadToken else {
                    return
                }

                if isCancellation(error) {
                    resetDownloadUI()
                    return
                }

                appendConsole("Error: \(error.localizedDescription)", level: .error)
                appendKnownIssueHints(for: error.localizedDescription)
            }

            guard activeDownloadToken == downloadToken else {
                return
            }

            isCancelling = false
            isDownloading = false
            downloadTask = nil
            activeDownloadToken = nil
        }
    }

    public func cancelDownload() {
        guard isDownloading, !isCancelling else { return }

        isCancelling = true
        progressText = "Cancelling..."
        appendConsole("Cancellation requested.", level: .warning)

        activeDownloadToken = nil
        downloadTask?.cancel()
        downloadTask = nil
        resetDownloadUI()

        Task {
            await downloadService.cancelCurrentDownload()
        }
    }

    public func clearConsole() {
        consoleEntries.removeAll()
    }

    private func resetDownloadUI() {
        isDownloading = false
        isCancelling = false
        progressText = "Idle"
        progressValue = 0
        currentTrackText = "-"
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

    private func appendKnownIssueHints(for message: String) {
        let lowered = message.lowercased()

        if lowered.contains("ffmpeg not found") {
            appendConsole("Hint: install ffmpeg with `brew install ffmpeg`, then reopen the app.", level: .warning)
        }

        if lowered.contains("http error 403") {
            appendConsole("Hint: YouTube returned 403. Update yt-dlp (`brew upgrade yt-dlp`) and retry.", level: .warning)
            appendConsole("Hint: If 403 persists for YouTube Music, try a playlist URL from https://www.youtube.com/playlist?list=... .", level: .warning)
        }
    }

    private func isCancellation(_ error: Error) -> Bool {
        if error is CancellationError {
            return true
        }

        if let downloadError = error as? PlaylistDownloadError, downloadError == .cancelled {
            return true
        }

        return false
    }

    private func normalizedPlaylistURL(from text: String) -> URL? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if
            let directURL = URL(string: trimmed),
            directURL.scheme?.hasPrefix("http") == true
        {
            return canonicalPlaylistURL(from: directURL)
        }

        guard let httpsURL = URL(string: "https://\(trimmed)") else {
            return nil
        }

        guard httpsURL.scheme?.hasPrefix("http") == true else {
            return nil
        }

        return canonicalPlaylistURL(from: httpsURL)
    }

    private func canonicalPlaylistURL(from url: URL) -> URL {
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return url
        }

        let host = components.host?.lowercased() ?? ""
        let isMusicHost = host == "music.youtube.com" || host == "www.music.youtube.com"
        guard isMusicHost else {
            return url
        }

        guard
            let list = components.queryItems?.first(where: { $0.name == "list" })?.value,
            !list.isEmpty
        else {
            return url
        }

        components.scheme = "https"
        components.host = "www.youtube.com"
        components.path = "/playlist"
        components.queryItems = [URLQueryItem(name: "list", value: list)]

        return components.url ?? url
    }
}
