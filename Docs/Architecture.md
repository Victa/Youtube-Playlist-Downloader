# Architecture

## Goals
- Fast startup and predictable UI state updates.
- Thin UI layer, testable business logic, isolated process execution.
- Strict boundaries so yt-dlp can be replaced or mocked in tests.

## Layers
- `YoutubePlaylistDownloaderApp` (Composition Root)
- `DownloadFeature` (UI + presentation state)
- `PlaylistDomain` (core models, domain errors, service protocol)
- `YTDLPKit` (yt-dlp integration, command building, output parsing)
- `ProcessRunner` (safe child-process runtime)
- `AppCore` (logging + shared infrastructure contracts)

## Dependency Direction
- App -> Feature -> Domain
- App -> Infrastructure (`YTDLPKit`, `ProcessRunner`, `AppCore`)
- `YTDLPKit` -> `Domain` + `ProcessRunner` + `AppCore`
- `Domain` depends on nothing else.

## Runtime Flow
1. User pastes playlist URL and picks destination.
2. `PlaylistDownloadViewModel` validates input and starts stream consumption.
3. `YTDLPDownloadService` builds yt-dlp command, starts child process via `ProcessRunner`.
4. `ProcessRunner` streams stdout/stderr as `AsyncThrowingStream` events.
5. `YTDLPEventParser` converts output lines into typed domain events.
6. ViewModel updates progress/log UI and handles cancellation/errors.

## Error Handling
- User-facing validation errors stay in `DownloadFeature`.
- Infrastructure failures map to `PlaylistDownloadError`.
- All thrown errors surface through stream termination and are shown in the log console.

## Security Defaults
- No elevated privileges.
- Subprocess launched with inherited user permissions only.
- Executable path is explicit and validated as executable.
- Destination path chosen with native folder picker.
