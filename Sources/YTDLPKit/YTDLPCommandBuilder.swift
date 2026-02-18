import Foundation
import PlaylistDomain

public struct YTDLPCommandBuilder {
    public init() {}

    public func makeArguments(
        for request: PlaylistDownloadRequest,
        retries: Int,
        ffmpegLocation: String? = nil
    ) -> [String] {
        var arguments = [
            "--yes-playlist",
            "--newline",
            "--progress",
            "--ignore-errors",
            "--format", "bestaudio[protocol!=m3u8][protocol!=m3u8_native]/bestaudio*/bestaudio/best",
            "--extract-audio",
            "--audio-format", "m4a",
            "--audio-quality", "0",
            "--add-metadata",
            "--embed-thumbnail",
            "--no-write-thumbnail",
            "--convert-thumbnails", "jpg",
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

        if let ffmpegLocation, !ffmpegLocation.isEmpty {
            arguments.insert(contentsOf: ["--ffmpeg-location", ffmpegLocation], at: 0)
        }

        return arguments
    }
}
