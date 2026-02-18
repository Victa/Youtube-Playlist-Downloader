import Foundation
import PlaylistDomain
import Testing

struct PlaylistModelsTests {
    @Test func requestHoldsInputURLs() {
        let playlistURL = URL(string: "https://music.youtube.com/playlist?list=PL1")!
        let destination = URL(fileURLWithPath: "/tmp/audio")

        let request = PlaylistDownloadRequest(playlistURL: playlistURL, destinationFolder: destination)

        #expect(request.playlistURL == playlistURL)
        #expect(request.destinationFolder == destination)
    }

    @Test func errorDescriptionsAreStable() {
        let error = PlaylistDownloadError.processFailed(code: 1, stderr: "boom")
        #expect(error.errorDescription?.contains("exit code 1") == true)
    }
}
