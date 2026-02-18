import Foundation
import PlaylistDomain
import ProcessRunner

public struct YTDLPEventParser {
    public init() {}

    public func parse(_ event: ProcessEvent) -> PlaylistDownloadEvent? {
        switch event {
        case let .stdout(line):
            return parseLine(line)
        case let .stderr(line):
            return parseLine(line, isErrorChannel: true)
        case .terminated:
            return nil
        }
    }

    private func parseLine(_ rawLine: String, isErrorChannel: Bool = false) -> PlaylistDownloadEvent {
        let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)

        if let progress = parseTrackProgress(from: line) {
            return .progress(progress)
        }

        if let percent = parsePercent(from: line) {
            return .progress(.percent(percent))
        }

        if let track = parseTrackStarted(from: line) {
            return .trackStarted(track)
        }

        if let track = parseTrackFinished(from: line) {
            return .trackFinished(track)
        }

        if line.localizedCaseInsensitiveContains("retry") {
            return .retrying(attempt: parseRetryAttempt(from: line), reason: line)
        }

        if let failed = parseFailure(from: line) {
            return failed
        }

        if isErrorChannel {
            return .log(message: "stderr: \(line)")
        }

        return .log(message: line)
    }

    private func parseTrackProgress(from line: String) -> DownloadProgress? {
        let pattern = #"Downloading item\s+(\d+)\s+of\s+(\d+)"#
        guard let captures = captures(pattern: pattern, in: line), captures.count == 2 else {
            return nil
        }

        guard let index = Int(captures[0]), let total = Int(captures[1]) else {
            return nil
        }

        return .track(index: index, total: total)
    }

    private func parseTrackStarted(from line: String) -> TrackMetadata? {
        guard line.contains("Destination:") else { return nil }

        let parts = line.components(separatedBy: "Destination:")
        guard let path = parts.last?.trimmingCharacters(in: .whitespaces), !path.isEmpty else {
            return nil
        }

        let filename = URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
        guard !filename.isEmpty else { return nil }

        return TrackMetadata(title: filename, artist: nil, album: nil, trackNumber: parseTrackNumber(from: filename))
    }

    private func parseTrackFinished(from line: String) -> TrackMetadata? {
        guard line.contains("has already been downloaded") || line.contains("Destination") else {
            return nil
        }

        if line.contains("has already been downloaded") {
            let title = line.replacingOccurrences(of: "[download]", with: "").trimmingCharacters(in: .whitespaces)
            return TrackMetadata(title: title, artist: nil, album: nil, trackNumber: nil)
        }

        if line.contains("[ExtractAudio]") && line.contains("Destination:") {
            let parts = line.components(separatedBy: "Destination:")
            guard let path = parts.last?.trimmingCharacters(in: .whitespaces), !path.isEmpty else {
                return nil
            }
            let filename = URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
            return TrackMetadata(title: filename, artist: nil, album: nil, trackNumber: parseTrackNumber(from: filename))
        }

        return nil
    }

    private func parseFailure(from line: String) -> PlaylistDownloadEvent? {
        guard line.localizedCaseInsensitiveContains("error") else {
            return nil
        }

        let title: String?
        if let idx = line.range(of: "ERROR:") {
            let message = line[idx.upperBound...].trimmingCharacters(in: .whitespaces)
            title = message.isEmpty ? nil : message
        } else {
            title = nil
        }

        return .failedTrack(title: title, error: line)
    }

    private func parseRetryAttempt(from line: String) -> Int? {
        let pattern = #"retry(?:ing)?\s*\(?([0-9]+)\)?"#
        guard let captures = captures(pattern: pattern, in: line, options: [.caseInsensitive]), let first = captures.first else {
            return nil
        }
        return Int(first)
    }

    private func parseTrackNumber(from filename: String) -> Int? {
        let pattern = #"^(\d{1,4})\s*-"#
        guard let captures = captures(pattern: pattern, in: filename), let first = captures.first else {
            return nil
        }
        return Int(first)
    }

    private func parsePercent(from line: String) -> Double? {
        let pattern = #"([0-9]+(?:\.[0-9]+)?)%"#
        guard let captures = captures(pattern: pattern, in: line), let value = captures.first else {
            return nil
        }

        return Double(value)
    }

    private func captures(
        pattern: String,
        in line: String,
        options: NSRegularExpression.Options = []
    ) -> [String]? {
        guard
            let regex = try? NSRegularExpression(pattern: pattern, options: options),
            let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line))
        else {
            return nil
        }

        var groups: [String] = []
        for index in 1 ..< match.numberOfRanges {
            guard let range = Range(match.range(at: index), in: line) else { continue }
            groups.append(String(line[range]))
        }

        return groups
    }
}
