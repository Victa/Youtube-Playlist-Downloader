import Foundation

public struct YTDLPOptions: Sendable, Equatable {
    public let executablePath: String
    public let retries: Int

    public init(executablePath: String = "/opt/homebrew/bin/yt-dlp", retries: Int = 3) {
        self.executablePath = executablePath
        self.retries = retries
    }
}
