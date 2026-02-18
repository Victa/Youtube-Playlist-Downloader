import AppCore
import DownloadFeature
import Foundation
import PlaylistDomain
import Testing

private struct NoOpLogger: Logger {
    func log(_ entry: LogEntry) {}
}

private actor FakeService: PlaylistDownloadServicing {
    func downloadPlaylist(request: PlaylistDownloadRequest) async -> AsyncThrowingStream<PlaylistDownloadEvent, Error> {
        AsyncThrowingStream { continuation in
            continuation.yield(.progress(.preparing))
            continuation.yield(.progress(.completed))
            continuation.finish()
        }
    }

    func cancelCurrentDownload() async {}
}

@MainActor
struct PlaylistDownloadViewModelTests {
    @Test func invalidInputShowsConsoleMessage() {
        let vm = PlaylistDownloadViewModel(downloadService: FakeService(), logger: NoOpLogger())
        vm.playlistURLText = "bad-url"

        vm.startDownload()

        #expect(vm.consoleText.contains("Invalid URL"))
    }
}
