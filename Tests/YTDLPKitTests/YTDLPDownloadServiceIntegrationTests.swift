import AppCore
import Foundation
import PlaylistDomain
import ProcessRunner
import Testing
import YTDLPKit

private struct NoOpLogger: Logger {
    func log(_ entry: LogEntry) {}
}

private actor StreamingProcessRunner: ProcessRunning {
    let events: [ProcessEvent]

    init(events: [ProcessEvent]) {
        self.events = events
    }

    func start(
        executablePath: String,
        arguments: [String],
        currentDirectory: URL?,
        environment: [String: String]
    ) async throws -> (UUID, AsyncThrowingStream<ProcessEvent, Error>) {
        let stream = AsyncThrowingStream<ProcessEvent, Error> { continuation in
            for event in events {
                continuation.yield(event)
            }
            continuation.finish()
        }

        return (UUID(), stream)
    }

    func terminate(id: UUID) async {}
}

struct YTDLPDownloadServiceIntegrationTests {
    @Test func emitsStructuredEventsAndCompletion() async throws {
        let runner = StreamingProcessRunner(events: [
            .stdout("[download] Downloading item 1 of 2"),
            .stdout("[download] 24.8% of 7.2MiB"),
            .stderr("HTTP 429. Retrying (2/10)..."),
            .terminated(0),
        ])

        let service = YTDLPDownloadService(
            options: .init(executablePath: "/bin/echo", retries: 3),
            processRunner: runner,
            logger: NoOpLogger()
        )

        let request = PlaylistDownloadRequest(
            playlistURL: URL(string: "https://music.youtube.com/playlist?list=PL1")!,
            destinationFolder: URL(fileURLWithPath: "/tmp")
        )

        let stream = await service.downloadPlaylist(request: request)

        var events: [PlaylistDownloadEvent] = []
        for try await event in stream {
            events.append(event)
        }

        #expect(events.contains(.progress(.preparing)))
        #expect(events.contains(.progress(.track(index: 1, total: 2))))
        #expect(events.contains(.progress(.percent(24.8))))
        #expect(events.contains(where: {
            if case .retrying = $0 { return true }
            return false
        }))
        #expect(events.contains(.progress(.completed)))
    }

    @Test func emitsProcessFailureForNonZeroExit() async {
        let runner = StreamingProcessRunner(events: [
            .stderr("ERROR: Video unavailable"),
            .terminated(1),
        ])

        let service = YTDLPDownloadService(
            options: .init(executablePath: "/bin/echo", retries: 3),
            processRunner: runner,
            logger: NoOpLogger()
        )

        let request = PlaylistDownloadRequest(
            playlistURL: URL(string: "https://music.youtube.com/playlist?list=PL1")!,
            destinationFolder: URL(fileURLWithPath: "/tmp")
        )

        let stream = await service.downloadPlaylist(request: request)

        do {
            for try await _ in stream {}
            Issue.record("Expected process failure for non-zero exit")
        } catch let error as PlaylistDownloadError {
            if case .processFailed = error {
                #expect(Bool(true))
            } else {
                Issue.record("Expected processFailed error, got \(error)")
            }
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }
}
