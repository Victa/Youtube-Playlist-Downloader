import Foundation
import PlaylistDomain
import Testing
import YTDLPKit

struct YTDLPCommandBuilderTests {
    @Test func commandContainsMetadataFlags() {
        let builder = YTDLPCommandBuilder()
        let request = PlaylistDownloadRequest(
            playlistURL: URL(string: "https://music.youtube.com/playlist?list=PL1")!,
            destinationFolder: URL(fileURLWithPath: "/tmp/audio")
        )

        let args = builder.makeArguments(for: request, retries: 3)

        #expect(args.contains("--add-metadata"))
        #expect(args.contains("--embed-thumbnail"))
        #expect(args.contains("--parse-metadata"))
    }
}
