import Foundation
import PlaylistDomain
import Testing
import YTDLPKit

struct YTDLPCommandBuilderTests {
    @Test func commandContainsMetadataAndResilienceFlags() {
        let builder = YTDLPCommandBuilder()
        let request = PlaylistDownloadRequest(
            playlistURL: URL(string: "https://music.youtube.com/playlist?list=PL1")!,
            destinationFolder: URL(fileURLWithPath: "/tmp/audio")
        )

        let args = builder.makeArguments(for: request, retries: 3)

        #expect(args.contains("--add-metadata"))
        #expect(args.contains("--embed-thumbnail"))
        #expect(args.contains("--no-write-thumbnail"))
        #expect(!args.contains("--write-thumbnail"))
        #expect(args.contains("--convert-thumbnails"))
        #expect(args.contains("--format"))
        #expect(args.contains("bestaudio[protocol!=m3u8][protocol!=m3u8_native]/bestaudio*/bestaudio/best"))
        #expect(args.contains("--audio-format"))
        #expect(args.contains("m4a"))
        #expect(args.contains("--extractor-retries"))
        #expect(args.contains("--fragment-retries"))
        #expect(args.contains("playlist_title:%(album)s"))
        #expect(args.contains("playlist_index:%(track_number)s"))
    }

    @Test func commandIncludesExplicitFFmpegLocationWhenProvided() {
        let builder = YTDLPCommandBuilder()
        let request = PlaylistDownloadRequest(
            playlistURL: URL(string: "https://music.youtube.com/playlist?list=PL1")!,
            destinationFolder: URL(fileURLWithPath: "/tmp/audio")
        )

        let args = builder.makeArguments(for: request, retries: 3, ffmpegLocation: "/opt/homebrew/bin")

        #expect(args.contains("--ffmpeg-location"))
        #expect(args.contains("/opt/homebrew/bin"))
    }
}
