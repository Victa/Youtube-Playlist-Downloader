import AppCore
import DownloadFeature
import SwiftUI
import YTDLPKit
import ProcessRunner

@main
struct YoutubePlaylistDownloaderAppMain: App {
    private let container: AppContainer

    init() {
        let logStore = ConsoleLogStore()
        let logger = StoreLogger(store: logStore)
        let processRunner = ProcessRunner(logger: logger)
        let service = YTDLPDownloadService(options: .init(), processRunner: processRunner, logger: logger)
        self.container = AppContainer(logger: logger, downloadService: service)
    }

    var body: some Scene {
        WindowGroup {
            PlaylistDownloadView(
                viewModel: PlaylistDownloadViewModel(
                    downloadService: container.downloadService,
                    logger: container.logger
                )
            )
        }
    }
}
