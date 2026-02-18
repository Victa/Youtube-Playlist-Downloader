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
                .disabled(viewModel.isDownloading)
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Status: \(viewModel.progressText)")
                    Spacer()
                    Text("Current: \(viewModel.currentTrackText)")
                        .lineLimit(1)
                }

                ProgressView(value: viewModel.progressValue, total: 100)
            }

            HStack {
                Button("Download") {
                    viewModel.startDownload()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!viewModel.canStartDownload)

                Button(viewModel.isCancelling ? "Cancelling..." : "Cancel") {
                    viewModel.cancelDownload()
                }
                .disabled(!viewModel.isDownloading || viewModel.isCancelling)

                Spacer()
            }

            HStack {
                Picker("Filter", selection: $viewModel.selectedFilter) {
                    ForEach(ConsoleFilter.allCases, id: \.self) { filter in
                        Text(filter.rawValue).tag(filter)
                    }
                }
                .pickerStyle(.segmented)

                Toggle("Auto-scroll", isOn: $viewModel.autoScrollEnabled)
                    .toggleStyle(.switch)
                    .frame(width: 140)

                Button("Clear") {
                    viewModel.clearConsole()
                }
            }

            ConsoleListView(
                entries: viewModel.filteredConsoleEntries,
                autoScrollEnabled: viewModel.autoScrollEnabled
            )
            .frame(minHeight: 280)
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.gray.opacity(0.25), lineWidth: 1)
            }
        }
        .padding(16)
        .frame(minWidth: 900, minHeight: 600)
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

private struct ConsoleListView: View {
    let entries: [ConsoleEntry]
    let autoScrollEnabled: Bool

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 6) {
                    ForEach(entries) { entry in
                        HStack(alignment: .top, spacing: 8) {
                            Text(Self.timeFormatter.string(from: entry.timestamp))
                                .foregroundStyle(.secondary)
                            Text("[\(entry.level.rawValue.uppercased())]")
                                .foregroundStyle(color(for: entry.level))
                            Text(entry.message)
                                .textSelection(.enabled)
                            Spacer(minLength: 0)
                        }
                        .font(.system(size: 12, weight: .regular, design: .monospaced))
                        .id(entry.id)
                    }
                }
                .padding(8)
            }
            .onChange(of: entries.count) {
                guard autoScrollEnabled, let last = entries.last else { return }
                withAnimation(.easeOut(duration: 0.15)) {
                    proxy.scrollTo(last.id, anchor: .bottom)
                }
            }
        }
    }

    private func color(for level: ConsoleEntry.Level) -> Color {
        switch level {
        case .info:
            return .blue
        case .warning:
            return .orange
        case .error:
            return .red
        }
    }
}
