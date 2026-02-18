import Foundation
import PlaylistDomain

public struct YTDLPCommandBuilder {
    public init() {}

    public func makeArguments(for request: PlaylistDownloadRequest, retries: Int) -> [String] {
        [
            "--yes-playlist",
            "--newline",
            "--progress",
            "--ignore-errors",
            "--extract-audio",
            "--audio-format", "mp3",
            "--audio-quality", "0",
            "--add-metadata",
            "--embed-thumbnail",
            "--convert-thumbnails", "jpg",
            "--write-thumbnail",
            "--parse-metadata", "playlist_title:%(album)s",
            "--parse-metadata", "playlist_index:%(track_number)s",
            "--parse-metadata", "%(artist,uploader)s:%(artist)s",
            "--parse-metadata", "%(upload_date>%Y)s:%(date)s",
            "--output", "%(playlist_index)03d - %(title)s.%(ext)s",
            "--paths", request.destinationFolder.path,
            "--retries", "\(retries)",
            "--fragment-retries", "\(retries)",
            "--extractor-retries", "\(retries)",
            request.playlistURL.absoluteString,
        ]
    }
}
