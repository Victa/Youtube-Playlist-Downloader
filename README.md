# Youtube Playlist Downloader

Swift macOS app foundation for downloading YouTube Music playlists using `yt-dlp`.

## Requirements
- macOS 14+
- Swift 6.2+
- `yt-dlp` installed (default path: `/opt/homebrew/bin/yt-dlp`)
- `ffmpeg` installed (`brew install ffmpeg`)

## Build and test
```bash
swift build
swift test --parallel
```

## Quality checks
```bash
./scripts/pre-commit-checks.sh
```

## Release
See `/Users/vcoulon2/Projects/YoutubePlaylistDownloader/Docs/Release.md` for build/export/notarization flow.

## Current architecture
See:
- `/Users/vcoulon2/Projects/YoutubePlaylistDownloader/Docs/Architecture.md`
- `/Users/vcoulon2/Projects/YoutubePlaylistDownloader/Docs/Roadmap.md`
