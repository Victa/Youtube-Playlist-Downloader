import AppCore
import Foundation
import PlaylistDomain
import ProcessRunner
import Testing
import YTDLPKit

private struct NoOpLogger: Logger {
    func log(_ entry: LogEntry) {}
}

private actor FakeProcessRunner: ProcessRunning {
    func start(
        executablePath: String,
        arguments: [String],
        currentDirectory: URL?,
        environment: [String: String]
    ) async throws -> (UUID, AsyncThrowingStream<ProcessEvent, Error>) {
        let stream = AsyncThrowingStream<ProcessEvent, Error> { continuation in
            continuation.yield(.terminated(0))
            continuation.finish()
        }

        return (UUID(), stream)
    }

    func terminate(id: UUID) async {}
}

struct YTDLPDownloadServiceTests {
    @Test func returnsInvalidDestinationWhenFolderIsMissing() async {
        let service = YTDLPDownloadService(
            options: .init(executablePath: "/bin/echo", retries: 1),
            processRunner: FakeProcessRunner(),
            logger: NoOpLogger()
        )

        let request = PlaylistDownloadRequest(
            playlistURL: URL(string: "https://music.youtube.com/playlist?list=PL1")!,
            destinationFolder: URL(fileURLWithPath: "/tmp/definitely-missing-folder-for-tests")
        )

        let stream = await service.downloadPlaylist(request: request)

        do {
            for try await _ in stream {}
            Issue.record("Expected stream to throw invalidDestination")
        } catch let error as PlaylistDownloadError {
            if case .invalidDestination = error {
                #expect(Bool(true))
            } else {
                Issue.record("Unexpected PlaylistDownloadError: \(error)")
            }
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }
}
