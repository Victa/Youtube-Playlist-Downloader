import Foundation

public struct YTDLPOptions: Sendable, Equatable {
    public let executablePath: String
    public let retries: Int
    public let ffmpegLocation: String?

    public init(
        executablePath: String = "/opt/homebrew/bin/yt-dlp",
        retries: Int = 3,
        ffmpegLocation: String? = YTDLPOptions.defaultFFmpegLocation()
    ) {
        self.executablePath = executablePath
        self.retries = retries
        self.ffmpegLocation = ffmpegLocation
    }

    public static func defaultFFmpegLocation() -> String? {
        let fileManager = FileManager.default
        let knownPaths = [
            "/opt/homebrew/bin/ffmpeg",
            "/usr/local/bin/ffmpeg",
        ]

        if let installed = knownPaths.first(where: { fileManager.isExecutableFile(atPath: $0) }) {
            return URL(fileURLWithPath: installed).deletingLastPathComponent().path
        }

        return nil
    }
}
