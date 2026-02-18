import AppCore
import Foundation
import PlaylistDomain

struct AppContainer {
    let logger: Logger
    let downloadService: any PlaylistDownloadServicing

    init(logger: Logger, downloadService: any PlaylistDownloadServicing) {
        self.logger = logger
        self.downloadService = downloadService
    }
}
