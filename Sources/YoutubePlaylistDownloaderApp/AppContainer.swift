import AppCore
import Foundation
import PlaylistDomain

struct AppContainer {
    let logger: Logger
    let downloadService: any PlaylistDownloadServicing
    let destinationBookmarkStore: DestinationBookmarkStoring

    init(
        logger: Logger,
        downloadService: any PlaylistDownloadServicing,
        destinationBookmarkStore: DestinationBookmarkStoring
    ) {
        self.logger = logger
        self.downloadService = downloadService
        self.destinationBookmarkStore = destinationBookmarkStore
    }
}
