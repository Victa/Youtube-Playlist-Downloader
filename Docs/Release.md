# Release Workflow

## Prerequisites
- Xcode command line tools installed.
- Apple Developer signing configured for your team.
- Notarytool keychain profile configured.

## 1) Build release artifact (Swift package)
```bash
./scripts/release/build-release.sh
```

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
