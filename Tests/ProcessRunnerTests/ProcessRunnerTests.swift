import AppCore
import Foundation
import ProcessRunner
import Testing

private struct NoOpLogger: Logger {
    func log(_ entry: LogEntry) {}
}

struct ProcessRunnerTests {
    @Test func startThrowsForInvalidExecutable() async {
        let runner = ProcessRunner(logger: NoOpLogger())

        await #expect(throws: Error.self) {
            _ = try await runner.start(
                executablePath: "/path/does-not-exist",
                arguments: [],
                currentDirectory: nil,
                environment: [:]
            )
        }
    }
}
