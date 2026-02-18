import AppCore
import Foundation
import Observation
import PlaylistDomain

@MainActor
@Observable
public final class PlaylistDownloadViewModel {
    public var playlistURLText: String = ""
    public var destinationFolder: URL?
    public var isDownloading = false
    public var progressText = "Idle"
    public var consoleText = ""

    private let downloadService: any PlaylistDownloadServicing
    private let logger: Logger
    private var downloadTask: Task<Void, Never>?

    public init(downloadService: any PlaylistDownloadServicing, logger: Logger) {
        self.downloadService = downloadService
        self.logger = logger
    }

    public func pickDestination(_ url: URL) {
        destinationFolder = url
    }

    public func startDownload() {
        guard
            let destinationFolder,
            let playlistURL = URL(string: playlistURLText),
            playlistURL.scheme?.hasPrefix("http") == true
        else {
            appendConsole("Invalid URL or destination.")
            return
        }

        isDownloading = true
        progressText = "Preparing..."

        let request = PlaylistDownloadRequest(playlistURL: playlistURL, destinationFolder: destinationFolder)

        downloadTask = Task {
            do {
                let stream = await downloadService.downloadPlaylist(request: request)
                for try await event in stream {
                    handle(event)
                }
            } catch {
                appendConsole("Error: \(error.localizedDescription)")
            }
            isDownloading = false
        }
    }

    public func cancelDownload() {
        downloadTask?.cancel()
        downloadTask = nil
        Task {
            await downloadService.cancelCurrentDownload()
        }
        isDownloading = false
        progressText = "Cancelled"
    }

    private func handle(_ event: PlaylistDownloadEvent) {
        switch event {
        case let .log(message):
            appendConsole(message)
            logger.log(.init(level: .info, message: message))
        case let .progress(progress):
            switch progress {
            case .preparing:
                progressText = "Preparing..."
            case let .track(index, total):
                if let total {
                    progressText = "Track \(index) of \(total)"
                } else {
                    progressText = "Track \(index)"
                }
            case let .percent(value):
                progressText = String(format: "%.1f%%", value)
            case .completed:
                progressText = "Completed"
            }
        case let .trackStarted(track):
            appendConsole("Started: \(track.title)")
        case let .trackFinished(track):
            appendConsole("Finished: \(track.title)")
        case let .retrying(attempt, reason):
            if let attempt {
                appendConsole("Retry \(attempt): \(reason ?? "")")
            } else {
                appendConsole("Retrying: \(reason ?? "")")
            }
        case let .failedTrack(title, error):
            appendConsole("Failed: \(title ?? "Unknown") - \(error)")
        }
    }

    private func appendConsole(_ message: String) {
        if consoleText.isEmpty {
            consoleText = message
        } else {
            consoleText += "\n\(message)"
        }
    }
}
