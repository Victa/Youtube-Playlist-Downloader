import Foundation

public struct PlaylistDownloadRequest: Sendable, Equatable {
    public let playlistURL: URL
    public let destinationFolder: URL

    public init(playlistURL: URL, destinationFolder: URL) {
        self.playlistURL = playlistURL
        self.destinationFolder = destinationFolder
    }
}

public enum DownloadProgress: Sendable, Equatable {
    case preparing
    case track(index: Int, total: Int?)
    case percent(Double)
    case completed
}

public struct TrackMetadata: Sendable, Equatable {
    public let title: String
    public let artist: String?
    public let album: String?
    public let trackNumber: Int?

    public init(title: String, artist: String?, album: String?, trackNumber: Int?) {
        self.title = title
        self.artist = artist
        self.album = album
        self.trackNumber = trackNumber
    }
}

public enum PlaylistDownloadEvent: Sendable, Equatable {
    case log(message: String)
    case progress(DownloadProgress)
    case trackStarted(TrackMetadata)
    case trackFinished(TrackMetadata)
    case retrying(attempt: Int?, reason: String?)
    case failedTrack(title: String?, error: String)
}

public enum PlaylistDownloadError: LocalizedError, Sendable, Equatable {
    case invalidURL
    case missingDestination
    case invalidDestination(path: String)
    case executableNotFound(path: String)
    case processFailed(code: Int32, stderr: String)
    case cancelled

    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "The playlist URL is invalid."
        case .missingDestination:
            return "Choose a destination folder before starting download."
        case let .invalidDestination(path):
            return "Invalid destination folder: \(path)"
        case let .executableNotFound(path):
            return "yt-dlp executable not found at path: \(path)"
        case let .processFailed(code, stderr):
            return "yt-dlp failed with exit code \(code): \(stderr)"
        case .cancelled:
            return "Download was cancelled."
        }
    }
}
