import AppCore
import Foundation
import PlaylistDomain
import ProcessRunner

public actor YTDLPDownloadService: PlaylistDownloadServicing {
    private let options: YTDLPOptions
    private let processRunner: ProcessRunning
    private let parser: YTDLPEventParser
    private let commandBuilder: YTDLPCommandBuilder
    private let logger: Logger
    private var currentProcessID: UUID?

    public init(
        options: YTDLPOptions,
        processRunner: ProcessRunning,
        parser: YTDLPEventParser = .init(),
        commandBuilder: YTDLPCommandBuilder = .init(),
        logger: Logger
    ) {
        self.options = options
        self.processRunner = processRunner
        self.parser = parser
        self.commandBuilder = commandBuilder
        self.logger = logger
    }

    public func downloadPlaylist(request: PlaylistDownloadRequest) async -> AsyncThrowingStream<PlaylistDownloadEvent, Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    try validate(request: request)

                    let args = commandBuilder.makeArguments(
                        for: request,
                        retries: options.retries,
                        ffmpegLocation: options.ffmpegLocation
                    )
                    let (processID, stream) = try await processRunner.start(
                        executablePath: options.executablePath,
                        arguments: args,
                        currentDirectory: request.destinationFolder,
                        environment: ProcessInfo.processInfo.environment
                    )

                    self.currentProcessID = processID
                    continuation.yield(.progress(.preparing))

                    var stderrBuffer: [String] = []

                    for try await event in stream {
                        try Task.checkCancellation()

                        if case let .stderr(line) = event {
                            stderrBuffer.append(line)
                        }

                        if case let .terminated(code) = event {
                            if code == 0 {
                                continuation.yield(.progress(.completed))
                                continuation.finish()
                                self.currentProcessID = nil
                                return
                            }

                            let mergedError = stderrBuffer.joined(separator: "\n")
                            throw PlaylistDownloadError.processFailed(code: code, stderr: mergedError)
                        }

                        if let parsed = parser.parse(event) {
                            continuation.yield(parsed)
                        }
                    }

                    continuation.finish()
                    self.currentProcessID = nil
                } catch is CancellationError {
                    await cancelCurrentDownload()
                    continuation.finish(throwing: PlaylistDownloadError.cancelled)
                } catch {
                    logger.log(.init(level: .error, message: error.localizedDescription))
                    continuation.finish(throwing: normalize(error: error))
                    self.currentProcessID = nil
                }
            }
        }
    }

    public func cancelCurrentDownload() async {
        guard let processID = currentProcessID else { return }
        await processRunner.terminate(id: processID)
        currentProcessID = nil
        logger.log(.init(level: .warning, message: "Download cancellation requested."))
    }

    private func validate(request: PlaylistDownloadRequest) throws {
        guard FileManager.default.isExecutableFile(atPath: options.executablePath) else {
            throw PlaylistDownloadError.executableNotFound(path: options.executablePath)
        }

        var isDirectory: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: request.destinationFolder.path, isDirectory: &isDirectory)
        guard exists, isDirectory.boolValue else {
            throw PlaylistDownloadError.invalidDestination(path: request.destinationFolder.path)
        }
    }

    private func normalize(error: Error) -> Error {
        if let downloadError = error as? PlaylistDownloadError {
            return downloadError
        }

        if let cocoa = error as? CocoaError, cocoa.code == .fileNoSuchFile {
            return PlaylistDownloadError.executableNotFound(path: options.executablePath)
        }

        return error
    }
}
