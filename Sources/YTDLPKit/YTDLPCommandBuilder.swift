import Foundation
import PlaylistDomain

public struct YTDLPCommandBuilder {
    public init() {}

    public func makeArguments(for request: PlaylistDownloadRequest, retries: Int) -> [String] {
        [
            "--newline",
            "--progress",
            "--ignore-errors",
            "--extract-audio",
            "--audio-format", "mp3",
            "--audio-quality", "0",
            "--embed-thumbnail",
            "--add-metadata",
            "--parse-metadata", "playlist_title:%(album)s",
            "--parse-metadata", "artist:%(artist)s",
            "--parse-metadata", "track:%(track_number)s",
            "--output", "\(request.destinationFolder.path)/%(playlist_index)03d - %(title)s.%(ext)s",
            "--paths", request.destinationFolder.path,
            "--retries", "\(retries)",
            request.playlistURL.absoluteString,
        ]
    }
}
