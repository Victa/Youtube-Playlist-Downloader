import AppKit
import SwiftUI

public struct PlaylistDownloadView: View {
    @State private var viewModel: PlaylistDownloadViewModel

    public init(viewModel: PlaylistDownloadViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Youtube Playlist Downloader")
                .font(.title2.bold())

            TextField("Paste YouTube Music playlist URL", text: $viewModel.playlistURLText)
                .textFieldStyle(.roundedBorder)

            HStack {
                Text(viewModel.destinationFolder?.path ?? "No destination selected")
                    .lineLimit(1)
                Spacer()
                Button("Choose Folder") {
                    chooseFolder()
                }
            }

            HStack {
                Button("Download") {
                    viewModel.startDownload()
                }
                .disabled(viewModel.isDownloading)

                Button("Cancel") {
                    viewModel.cancelDownload()
                }
                .disabled(!viewModel.isDownloading)

                Spacer()
                Text(viewModel.progressText)
            }

            TextEditor(text: $viewModel.consoleText)
                .font(.system(.body, design: .monospaced))
                .frame(minHeight: 260)
        }
        .padding(16)
        .frame(minWidth: 820, minHeight: 520)
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true

        if panel.runModal() == .OK, let url = panel.url {
            viewModel.pickDestination(url)
        }
    }
}
