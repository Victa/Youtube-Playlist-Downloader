# Release Workflow

## Prerequisites
- Xcode command line tools installed.
- Apple Developer signing configured for your team.
- Notarytool keychain profile configured.

## 1) Build release artifact (`.app` bundle from Swift package)
```bash
./scripts/release/build-release.sh
```

This produces:
- `dist/YoutubePlaylistDownloader.app`
- `dist/YoutubePlaylistDownloader-macos.zip`

## 2) Archive/export signed .app (Xcode project flow)
```bash
./scripts/release/export-archive.sh <Project.xcodeproj> <Scheme> <ArchivePath>
```

## 3) Notarize + staple
```bash
source Config/Notarization.env.example
./scripts/release/notarize-app.sh /path/to/App.zip
```

## Notes
- `Config/Signing.xcconfig` and `Config/ExportOptions.plist` are intended to be shared by Release build settings.
- For CI, inject `NOTARYTOOL_PROFILE` via secret-backed keychain setup.
- For unsigned local builds, the app may need right-click -> Open on first launch.
