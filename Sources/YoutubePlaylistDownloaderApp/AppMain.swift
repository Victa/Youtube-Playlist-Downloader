import AppCore
import DownloadFeature
import ProcessRunner
import SwiftUI
import YTDLPKit

@main
struct YoutubePlaylistDownloaderAppMain: App {
    private let container: AppContainer

    init() {
        let logStore = ConsoleLogStore()
        let logger = StoreLogger(store: logStore)
        let processRunner = ProcessRunner(logger: logger)
        let service = YTDLPDownloadService(options: .init(), processRunner: processRunner, logger: logger)
        let bookmarkStore = UserDefaultsDestinationBookmarkStore()

        self.container = AppContainer(
            logger: logger,
            downloadService: service,
            destinationBookmarkStore: bookmarkStore
        )
    }

    var body: some Scene {
        WindowGroup {
            PlaylistDownloadView(
                viewModel: PlaylistDownloadViewModel(
                    downloadService: container.downloadService,
                    logger: container.logger,
                    destinationBookmarkStore: container.destinationBookmarkStore
                )
            )
        }
    }
}
