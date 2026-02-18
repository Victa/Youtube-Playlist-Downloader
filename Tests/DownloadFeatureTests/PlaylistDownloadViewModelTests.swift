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
            continuation.yield(.trackStarted(.init(title: "Track 1", artist: nil, album: nil, trackNumber: 1)))
            continuation.yield(.retrying(attempt: 2, reason: "HTTP 429"))
            continuation.yield(.progress(.completed))
            continuation.finish()
        }
    }

    func cancelCurrentDownload() async {}
}

private actor CapturingService: PlaylistDownloadServicing {
    private(set) var lastRequest: PlaylistDownloadRequest?

    func downloadPlaylist(request: PlaylistDownloadRequest) async -> AsyncThrowingStream<PlaylistDownloadEvent, Error> {
        lastRequest = request
        return AsyncThrowingStream { continuation in
            continuation.finish()
        }
    }

    func cancelCurrentDownload() async {}

    func capturedRequest() -> PlaylistDownloadRequest? {
        lastRequest
    }
}

private actor HangingService: PlaylistDownloadServicing {
    private var continuation: AsyncThrowingStream<PlaylistDownloadEvent, Error>.Continuation?

    func downloadPlaylist(request: PlaylistDownloadRequest) async -> AsyncThrowingStream<PlaylistDownloadEvent, Error> {
        AsyncThrowingStream { continuation in
            self.continuation = continuation
            continuation.yield(.progress(.track(index: 1, total: 10)))
            continuation.yield(.trackStarted(.init(title: "Track 1", artist: nil, album: nil, trackNumber: 1)))
        }
    }

    func cancelCurrentDownload() async {
        continuation?.finish(throwing: PlaylistDownloadError.cancelled)
        continuation = nil
    }
}

private final class InMemoryBookmarkStore: DestinationBookmarkStoring, @unchecked Sendable {
    var saved: URL?

    func saveDestination(_ url: URL) throws {
        saved = url
    }

    func loadDestination() -> URL? {
        saved
    }
}

@MainActor
struct PlaylistDownloadViewModelTests {
    @Test func invalidInputCreatesErrorEntry() {
        let vm = PlaylistDownloadViewModel(downloadService: FakeService(), logger: NoOpLogger())
        vm.playlistURLText = "bad-url"

        vm.startDownload()

        #expect(vm.consoleEntries.last?.level == .error)
        #expect(vm.consoleEntries.last?.message.contains("Invalid URL") == true)
    }

    @Test func destinationIsRestoredFromBookmarkStore() {
        let store = InMemoryBookmarkStore()
        store.saved = URL(fileURLWithPath: "/tmp")

        let vm = PlaylistDownloadViewModel(
            downloadService: FakeService(),
            logger: NoOpLogger(),
            destinationBookmarkStore: store
        )

        #expect(vm.destinationFolder?.path == "/tmp")
    }

    @Test func filtersConsoleEntriesBySeverity() {
        let vm = PlaylistDownloadViewModel(downloadService: FakeService(), logger: NoOpLogger())
        vm.pickDestination(URL(fileURLWithPath: "/tmp"))
        vm.playlistURLText = "https://music.youtube.com/playlist?list=PL1"

        vm.startDownload()

        vm.selectedFilter = .warning
        #expect(vm.filteredConsoleEntries.allSatisfy { $0.level == .warning })
    }

    @Test func acceptsPlaylistURLWithoutScheme() {
        let vm = PlaylistDownloadViewModel(downloadService: FakeService(), logger: NoOpLogger())
        vm.pickDestination(URL(fileURLWithPath: "/tmp"))
        vm.playlistURLText = "music.youtube.com/playlist?list=PL1"

        vm.startDownload()

        #expect(vm.consoleEntries.contains { $0.message.contains("Invalid URL") } == false)
    }

    @Test func canonicalizesMusicPlaylistURLToMainYoutubePlaylist() async {
        let service = CapturingService()
        let vm = PlaylistDownloadViewModel(downloadService: service, logger: NoOpLogger())
        vm.pickDestination(URL(fileURLWithPath: "/tmp"))
        vm.playlistURLText = "music.youtube.com/playlist?list=PL123"

        vm.startDownload()
        try? await Task.sleep(for: .milliseconds(20))

        let request = await service.capturedRequest()
        #expect(request?.playlistURL.absoluteString == "https://www.youtube.com/playlist?list=PL123")
    }

    @Test func capsConsoleEntriesForPerformance() {
        let vm = PlaylistDownloadViewModel(downloadService: FakeService(), logger: NoOpLogger())

        for _ in 0 ..< 2_100 {
            vm.startDownload()
        }

        #expect(vm.consoleEntries.count == 2_000)
    }

    @Test func cancelResetsUIAndKeepsConsole() async {
        let vm = PlaylistDownloadViewModel(downloadService: HangingService(), logger: NoOpLogger())
        vm.pickDestination(URL(fileURLWithPath: "/tmp"))
        vm.playlistURLText = "https://music.youtube.com/playlist?list=PL1"

        vm.startDownload()
        try? await Task.sleep(for: .milliseconds(20))

        #expect(vm.isDownloading == true)
        #expect(vm.consoleEntries.isEmpty == false)

        vm.cancelDownload()
        try? await Task.sleep(for: .milliseconds(20))

        #expect(vm.isDownloading == false)
        #expect(vm.isCancelling == false)
        #expect(vm.progressText == "Idle")
        #expect(vm.progressValue == 0)
        #expect(vm.currentTrackText == "-")
        #expect(vm.consoleEntries.isEmpty == false)
    }
}
