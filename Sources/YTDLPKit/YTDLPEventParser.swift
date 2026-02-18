import Foundation
import PlaylistDomain
import ProcessRunner

public struct YTDLPEventParser {
    public init() {}

    public func parse(_ event: ProcessEvent) -> PlaylistDownloadEvent? {
        switch event {
        case let .stdout(line):
            if line.contains("[download]") {
                if let percent = parsePercent(from: line) {
                    return .progress(.percent(percent))
                }
                return .log(message: line.trimmingCharacters(in: .whitespacesAndNewlines))
            }
            if line.contains("[ExtractAudio]") {
                return .log(message: line.trimmingCharacters(in: .whitespacesAndNewlines))
            }
            return .log(message: line.trimmingCharacters(in: .whitespacesAndNewlines))
        case let .stderr(line):
            return .log(message: "stderr: \(line.trimmingCharacters(in: .whitespacesAndNewlines))")
        case .terminated:
            return nil
        }
    }

    private func parsePercent(from line: String) -> Double? {
        let pattern = #"([0-9]+(?:\.[0-9]+)?)%"#
        guard
            let regex = try? NSRegularExpression(pattern: pattern),
            let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
            let range = Range(match.range(at: 1), in: line)
        else {
            return nil
        }

        return Double(line[range])
    }
}
