import Foundation

public protocol PlaylistDownloadServicing: Actor {
    func downloadPlaylist(request: PlaylistDownloadRequest) async -> AsyncThrowingStream<PlaylistDownloadEvent, Error>
    func cancelCurrentDownload() async
}
