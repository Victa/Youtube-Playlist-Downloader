import AppCore
import Foundation

public enum ProcessEvent: Sendable, Equatable {
    case stdout(String)
    case stderr(String)
    case terminated(Int32)
}

public protocol ProcessRunning: Sendable {
    func start(
        executablePath: String,
        arguments: [String],
        currentDirectory: URL?,
        environment: [String: String]
    ) async throws -> (UUID, AsyncThrowingStream<ProcessEvent, Error>)
    func terminate(id: UUID) async
}

public actor ProcessRunner: ProcessRunning {
    private var processes: [UUID: Process] = [:]
    private let logger: Logger

    public init(logger: Logger) {
        self.logger = logger
    }

    public func start(
        executablePath: String,
        arguments: [String],
        currentDirectory: URL?,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) async throws -> (UUID, AsyncThrowingStream<ProcessEvent, Error>) {
        guard FileManager.default.isExecutableFile(atPath: executablePath) else {
            throw CocoaError(.fileNoSuchFile)
        }

        let id = UUID()
        let process = Process()
        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()

        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments
        process.currentDirectoryURL = currentDirectory
        process.environment = environment
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        let stream = AsyncThrowingStream<ProcessEvent, Error> { continuation in
            stdoutPipe.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                if data.isEmpty { return }
                if let line = String(data: data, encoding: .utf8), !line.isEmpty {
                    continuation.yield(.stdout(line))
                }
            }

            stderrPipe.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                if data.isEmpty { return }
                if let line = String(data: data, encoding: .utf8), !line.isEmpty {
                    continuation.yield(.stderr(line))
                }
            }

            process.terminationHandler = { [weak self] proc in
                stdoutPipe.fileHandleForReading.readabilityHandler = nil
                stderrPipe.fileHandleForReading.readabilityHandler = nil
                continuation.yield(.terminated(proc.terminationStatus))
                continuation.finish()
                Task {
                    await self?.removeProcess(id)
                }
            }

            continuation.onTermination = { [weak process] _ in
                if process?.isRunning == true {
                    process?.terminate()
                }
            }
        }

        do {
            try process.run()
            processes[id] = process
            logger.log(.init(level: .info, message: "Started process: \(executablePath)"))
            return (id, stream)
        } catch {
            logger.log(.init(level: .error, message: "Failed to start process: \(error.localizedDescription)"))
            throw error
        }
    }

    public func terminate(id: UUID) async {
        guard let process = processes[id] else { return }
        if process.isRunning {
            process.terminate()
            logger.log(.init(level: .warning, message: "Terminated process: \(id)"))
        }
        processes[id] = nil
    }

    private func removeProcess(_ id: UUID) {
        processes[id] = nil
    }
}
